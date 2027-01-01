shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 p=world_pos.xz;
 float a=sin(p.x*2.4+p.y*.7+TIME*1.7)*sin(p.y*1.9-p.x*.6-TIME*1.2);
 float b=sin(p.x*.87-p.y*1.2+TIME*.7);
 ALBEDO=mix(vec3(.026,.057,.061),vec3(.09,.19,.17),.43+.20*a+.15*b);
 ROUGHNESS=.30;
 SPECULAR=.5;
 NORMAL_MAP=vec3(.5+.11*a,.5+.12*b,1.0);
}

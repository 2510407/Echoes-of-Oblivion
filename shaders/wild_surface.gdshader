shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform vec4 pigment : source_color=vec4(.30,.25,.19,1.);
uniform float grain=0.;
varying vec3 world_pos;
float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=world_pos.xz+vec2(world_pos.y*.41,world_pos.y*.75);
 float blotch=noise(p*2.);
 float granules=noise(p*18.);
 float weather=noise(p*.6+2.5);
 float fibres=noise(vec2(p.x*26.,p.y*1.9));
 float cracks=1.-smoothstep(.015,.06,abs(noise(vec2(p.x*7.,p.y*.6))-.49));
 vec3 col=pigment.rgb*(.72+.21*blotch+.12*granules+.15*weather);
 col=mix(col,pigment.rgb*(.63+.47*fibres)*(1.-.19*cracks),grain);
 ALBEDO=col;ROUGHNESS=.94;SPECULAR=.10;
}

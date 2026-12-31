shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 wpos;
float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){wpos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wpos.xz;
 float large=noise(p*.28);
 float mid=noise(p*1.7);
 float detail=noise(p*11.);
 float grit=noise(p*32.);
 float road=abs(p.x-5.*sin((p.y-100.)*.10));
 float path=1.-smoothstep(1.55+mid*.2,2.75+mid*.8,road);
 float branch=1.-smoothstep(.8,2.3,abs(p.y-(99.+sin(p.x*.15)*2.5)));
 branch*=1.-smoothstep(18.,22.,abs(p.x));
 float square=1.-smoothstep(4.9,9.4,length(vec2((p.x-2.)*.80,(p.y-121.)*.85)));
 path=max(path,max(square*.94,branch*.87));
 vec3 moss=mix(vec3(.115,.158,.11),vec3(.26,.29,.173),large);
 moss=mix(moss,vec3(.17,.19,.16),smoothstep(.66,.82,mid));
 moss*=.83+.20*detail+.1*grit;
 vec3 mud=mix(vec3(.235,.193,.145),vec3(.395,.33,.237),large*.65+mid*.35);
 mud*=.83+.2*detail+.07*grit;
 float gravel=smoothstep(.78,.91,noise(p*16.3));
 mud=mix(mud,vec3(.47,.44,.35),gravel*.38);
 float track=(1.-smoothstep(0.,.08,abs(road-.89)))*path*.14;
 ALBEDO=mix(moss,mud,path)*(1.-track);
 ROUGHNESS=.98;
 SPECULAR=.08;
}

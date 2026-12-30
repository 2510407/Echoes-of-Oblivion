shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 shallow : source_color = vec4(0.13,0.49,0.45,1);
uniform vec4 deep : source_color = vec4(0.05,0.23,0.30,1);
varying vec2 p;
void vertex() {
 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
 VERTEX.y+=0.025*sin(VERTEX.x*2.4+TIME*1.25)+0.017*sin(VERTEX.z*3.1-TIME*1.5);
}
void fragment() {
 float a=sin(p.x*1.9+p.y*2.6+TIME*1.1);
 float b=sin(p.x*3.0-p.y*1.1-TIME*0.8);
 float ripple=pow(max(0.0,a*b),6.0);
 float edge=smoothstep(0.4,0.98,length(UV*2.0-1.0));
 vec3 col=mix(deep.rgb,shallow.rgb,0.35+edge*0.5);
 ALBEDO=col+vec3(0.23,0.35,0.28)*ripple;
 ROUGHNESS=0.18;
 METALLIC=0.15;
 SPECULAR=0.7;
}

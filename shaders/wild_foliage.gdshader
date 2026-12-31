shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_disabled;
uniform vec4 tint : source_color=vec4(.21,.29,.18,1.);
uniform float sway=.035;
uniform float grass=0.;
varying vec3 local;
varying vec3 col;
void vertex(){
 local=VERTEX;col=COLOR.rgb;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX.x+=sin(TIME*1.5+p.x*.45+p.z*.48)*sway*max(0.,VERTEX.y);
 VERTEX.z+=cos(TIME*1.2+p.z*.35)*sway*max(0.,VERTEX.y)*.55;
}
void fragment(){
 float grain=fract(sin(dot(floor(local*24.),vec3(19.23,63.1,27.8)))*43758.54);
 float y=clamp(local.y*.35,0.,1.);
 ALBEDO=tint.rgb*mix(vec3(.70,.77,.68),vec3(1.13,1.07,.84),y)*col*(.87+.18*grain);
 if(grass>.5) ALBEDO*=.68+.56*clamp(local.y*2.,0.,1.);
 ROUGHNESS=.97;
}

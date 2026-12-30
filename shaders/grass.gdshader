shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
varying vec3 blade_tint;
varying float height_along;
void vertex() {
 vec3 root=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz;
 float s=sin(root.x*0.35+root.z*0.29-TIME*1.35);
 float gust=sin(root.x*0.12-root.z*0.16+TIME*0.65);
 float bend=pow(clamp(VERTEX.y,0.0,1.0),1.7);
 VERTEX.x+=bend*(0.11*s+0.08*gust);
 VERTEX.z+=bend*(0.06*s);
 blade_tint=COLOR.rgb;
 height_along=clamp(UV.y,0.0,1.0);
 NORMAL=normalize(vec3(NORMAL.x*0.36,0.82,NORMAL.z*0.36));
}
void fragment(){
 ALBEDO=blade_tint*mix(vec3(0.45,0.58,0.49),vec3(0.88,0.98,0.75),height_along);
 ROUGHNESS=1.0;
}

shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec4 pigment : source_color = vec4(0.4,0.5,0.4,1);
uniform float luminosity = 0.0;
uniform float rim_strength = 0.16;
void fragment() {
 ALBEDO=pigment.rgb;
 ROUGHNESS=0.85;
 float rim=pow(1.0-max(dot(normalize(NORMAL),normalize(VIEW)),0.0),3.0);
 EMISSION=pigment.rgb*luminosity+vec3(0.34,0.57,0.56)*rim*rim_strength;
}
void light() {
 float nl=dot(normalize(NORMAL),normalize(LIGHT));
 float light_band=mix(0.32,0.74,smoothstep(-0.12,0.20,nl));
 light_band=mix(light_band,1.0,smoothstep(0.38,0.68,nl));
 DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*ATTENUATION*light_band*0.92;
}

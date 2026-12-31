shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_disabled;
uniform vec4 tint:source_color=vec4(0.08,0.24,0.24,1.0);
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
 float weave=sin(pos.x*150.0)*sin(pos.y*160.0);
 ALBEDO=tint.rgb*(0.86+0.10*sin(pos.x*17.0)+0.022*weave);
 ROUGHNESS=0.98;
}

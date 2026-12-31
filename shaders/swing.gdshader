shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
uniform vec4 tint : source_color=vec4(1.0,.58,.23,1.);
uniform float fade=1.;
uniform float progress=0.;
uniform float intensity=1.;
uniform float trail=0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.54);}
void fragment(){
 float u=UV.x;float v=UV.y;
 float edge=pow(smoothstep(.48,1.,v),5.);
 float body=pow(max(0.,sin(v*3.14159)),1.7);
 float grain=hash(floor(vec2(u*56.,v*11.)));
 float filaments=.63+.37*sin(u*95.+v*25.+progress*12.);
 float tip=pow(max(0.,sin(u*3.14159)),.45);
 float head=smoothstep(-.085,.10,progress-u);
 float tail=smoothstep(-.08,.30,u-progress+.84);
 float sweep=mix(head*tail,1.,trail);
 float falloff=mix(tip,smoothstep(0.,.28,u),trail);
 vec3 hue=mix(tint.rgb,vec3(1.,.96,.82),edge*.9+body*.12);
 ALBEDO=hue;
 ALPHA=fade*falloff*sweep*intensity*(body*(.28+.22*filaments)*(.72+.28*grain)+edge*.96);
}

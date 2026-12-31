shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
uniform vec4 tint : source_color=vec4(.5,.42,.30,1.);
uniform float fade=1.;
uniform float seed=0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.54);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec2 p=UV*2.-1.;
 float cloud=exp(-dot(p,p)*3.3)*(1.-smoothstep(.75,1.,length(p)));
 cloud*=noise(UV*5.+seed)*.55+.45;
 ALBEDO=tint.rgb;
 ALPHA=fade*cloud*.43;
}

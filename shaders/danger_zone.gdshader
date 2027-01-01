shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform vec4 tint : source_color = vec4(.91,.25,.12,1.);
uniform float progress = 0.;
uniform float active = 0.;
uniform float rectangular = 0.;
void fragment(){
 vec2 q=UV*2.-1.;
 float d=mix(length(q),max(abs(q.x),abs(q.y)),rectangular);
 float edge=smoothstep(.88,.95,d)*(1.-smoothstep(.98,1.0,d));
 float fill=(1.-smoothstep(.95,1.0,d));
 float sweep=step(d,progress);
 float stripes=.5+.5*sin((q.x+q.y)*29.-TIME*5.);
 float alpha=fill*(.08+.08*stripes+.14*sweep)+edge*.62;
 alpha=mix(alpha,fill*(.20+.13*stripes)+edge*.50,active);
 ALBEDO=tint.rgb;
 EMISSION=tint.rgb*.50;
 ALPHA=alpha;
}

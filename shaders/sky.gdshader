shader_type sky;
uniform vec4 zenith : source_color = vec4(0.18,0.40,0.60,1);
uniform vec4 horizon : source_color = vec4(0.66,0.78,0.81,1);
uniform vec4 sun_color : source_color = vec4(1.0,0.80,0.48,1);
uniform vec3 sun_direction = vec3(-0.49,0.55,-0.68);
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){
 vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.04)*0.26+noise(p*4.1)*0.13+noise(p*8.2)*0.06;}
void sky(){
 vec3 d=normalize(EYEDIR);
 float h=max(d.y,0.0);
 vec3 col=mix(horizon.rgb,zenith.rgb,pow(h,0.5));
 float ds=max(dot(d,normalize(sun_direction)),0.0);
 col=mix(col,sun_color.rgb,pow(ds,11.0)*0.22);
 col+=sun_color.rgb*pow(ds,380.0)*1.5;
 col+=sun_color.rgb*smoothstep(0.9982,0.9995,ds)*2.0;
 vec2 cloud=d.xz/(max(d.y,0.0)+0.22)*2.4+vec2(TIME*0.008,0.0);
 float f=fbm(cloud+vec2(fbm(cloud*0.43)));
 float m=smoothstep(0.52,0.70,f)*smoothstep(0.025,0.22,d.y);
 vec3 c=mix(vec3(0.67,0.78,0.84),vec3(0.95,0.93,0.86),smoothstep(0.54,0.76,f));
 COLOR=mix(col,c,m*0.87);
}

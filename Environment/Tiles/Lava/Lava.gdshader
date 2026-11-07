shader_type canvas_item;
render_mode unshaded;
uniform vec2 cavity;
uniform float t;
uniform float wave_height = 3.0;
uniform float gradient_depth = 32.0;
uniform vec2 impact=vec2(-10000.,10.);
uniform float ink_strength = 0.16;
uniform float dot_spacing = 7.0;
uniform float flow_speed = 2.0;
varying vec2 lava_position;
void vertex() {
 lava_position = VERTEX;
}
float ink_dot(vec2 pos, float angle, vec2 offset) {
 vec2 axis = vec2(cos(angle), sin(angle));
 vec2 grid = vec2(dot(pos,axis),dot(pos,vec2(-axis.y,axis.x))) / dot_spacing;
 float radius = length(fract(grid + offset) - 0.5);
 return 1.0 - smoothstep(0.10,0.23,radius);
}
void fragment(){
 vec2 p=floor(UV);
 float dx=abs(p.x-impact.x);
 float crest=wave_height*pow(max(0.,sin(p.x*.13+t*2.+sin(p.x*.07-t))),4.)+6.*exp(-abs(dx-impact.y*22.)*.4-impact.y*3.);
 float depth=p.y+floor(crest)-cavity.y*exp(-pow((p.x-cavity.x)/5.,2.));
 // Keep the silhouette pixelated while the body blends continuously with depth.
 float blend_depth = max(UV.y, 0.0) / gradient_depth;
 vec3 yellow = vec3(242., 171., 55.) / 255.;
 vec3 orange = vec3(205., 95., 42.) / 255.;
 vec3 lava_red = vec3(209., 58., 42.) / 255.;
 vec3 body = mix(yellow, orange, smoothstep(0., .6, blend_depth));
 body = mix(body, lava_red, smoothstep(.6, 1., blend_depth));
 float travel = t * flow_speed;
 vec2 flow = lava_position - vec2(travel,0.15*travel);
 flow.y += 1.8*sin(flow.x*0.06 + travel*0.035);
 vec4 ink = vec4(ink_dot(flow,0.262,vec2(0.12,0.25)),
                 ink_dot(flow,1.309,vec2(0.42,0.18)),
                 ink_dot(flow,0.0,vec2(0.24,0.63)),
                 ink_dot(flow,0.785,vec2(0.72,0.37)));
 body *= 1.0 - ink_strength*smoothstep(1.0,6.0,depth)*(ink.rgb + 0.5*ink.a);
 float bubble=length(vec2(mod(p.x+5.,29.)-14.,p.y+3.+2.*sin(t*4.+floor(p.x/29.))));
 bool rim=abs(bubble-2.)<.55 && sin(t*3.+floor(p.x/29.)*2.)>.55;
 // Do not draw a translucent heat/glow band above the surface. It reads as a
 // rectangular CRT overlay at this game's pixel scale and exposes the lava
 // mesh boundary. The crest itself remains bright and animated.
 COLOR=depth>=0.?vec4(depth<1.?vec3(1.,.91,.21):body,1.):vec4(0.);
}




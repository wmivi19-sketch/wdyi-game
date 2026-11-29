shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
float h(vec2 p){return fract(sin(dot(p,vec2(173.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
void fragment(){
	vec2 p=UV*2.-1.;
	float a=atan(p.y,p.x+.00001),r=length(p);
	float radius=.64+.034*sin(a*3.+.7)+.026*sin(a*7.)+.018*n(p*22.);
	float d=abs(r-radius);
	float drift=n(p*18.)*.55+n(p*61.)*.45;
	float ash=exp(-d*d/(.0012+.005*drift))*(.44+.56*drift);
	ash*=.42+.58*smoothstep(.10,.67,n(p*5.3));
	float scatter=smoothstep(.77,.92,n(p*90.))*exp(-d*d/.033);
	ALBEDO=mix(vec3(.47,.46,.44),vec3(.68,.66,.61),drift);
	ALPHA=clamp(ash*.81+scatter*.26,0.,.86);
}

shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D clouds : source_color, filter_linear_mipmap;
varying vec3 point;
float h(float p){return fract(sin(p*137.13)*43758.54);}
float smooth_noise(float u){return mix(h(floor(u)),h(floor(u)+1.),smoothstep(0.,1.,fract(u)));}
void vertex(){point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 ray=normalize(point-CAMERA_POSITION_WORLD);
	float az=atan(ray.z,ray.x+0.00001),y=ray.y;
	vec3 c=mix(vec3(.59,.59,.64),vec3(.19,.23,.36),smoothstep(-.09,.64,y));
	float band=.33*sin(az*11.+y*19.)+.20*sin(az*20.-y*34.)+.10*sin(az*49.+y*43.);
	float cloud=dot(texture(clouds,vec2(.12+.74*(az/6.283+.5),clamp(.42-y*.56,.10,.70))).rgb,vec3(.30,.56,.14));
	c+=vec3(.16,.16,.17)*(cloud-.53);
	c+=vec3(.065,.062,.070)*band*exp(-abs(y)*3.);
	float ridge=-.12+.085*smooth_noise(az*9.)+.030*smooth_noise(az*33.);
	c=mix(vec3(.34,.37,.44),c,smoothstep(ridge-.003,ridge+.004,y));
	float u=az*38.; float roof=-.15+.027*h(floor(u))-.044*abs(fract(u)-.5);
	c=mix(vec3(.22,.24,.29),c,smoothstep(roof-.002,roof+.002,y));
	ALBEDO=c;
}

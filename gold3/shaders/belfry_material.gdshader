shader_type spatial;
render_mode cull_disabled;
uniform vec4 base : source_color;
uniform sampler2D masonry : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D carving : source_color, filter_linear_mipmap_anisotropic;
uniform bool wood = false;
uniform float metal = 0.0;
varying vec3 local;
varying vec3 face;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void vertex(){ local=VERTEX; face=NORMAL; }
void fragment(){
	vec2 p = vec2(local.x+.38*local.z,local.y+local.z);
	vec3 axes=abs(face);
	vec2 plane=axes.y>.7 ? local.xz : (axes.x>.7 ? local.zy : local.xy);
	float n=noise2(p*3.)*.63+noise2(p*14.)*.37;
	vec3 c=base.rgb*(.82+.32*n);
	if(wood){
		float grain = sin(34.*p.y + 6.*noise2(vec2(p.x*.5,p.y*2.)));
		vec2 grain_uv=vec2(plane.x*.24,plane.y*1.27);
		vec2 sample_uv=vec2(.135,.355)+abs(fract(grain_uv)*2.-1.)*vec2(.31,.023);
		vec3 cut=textureGrad(carving,sample_uv,dFdx(grain_uv)*vec2(.62,.046),dFdy(grain_uv)*vec2(.62,.046)).rgb;
		c *= (.66+.64*dot(cut,vec3(.36,.46,.18)))*(.95+.055*grain);
	
	} else if(metal>.4) {
		c=mix(c,vec3(.13,.22,.20),.50*smoothstep(.50,.80,n));
		float angle=atan(local.z,local.x+.00001);
		float engraving=abs(local.y-(1.115+.065*cos(angle*18.)));
		c*=1.-.55*(1.-smoothstep(.008,.018,engraving));
		c+=vec3(.13,.10,.048)*(1.-smoothstep(.005,.013,abs(engraving-.023)));
	} else {
		vec3 block=texture(masonry,plane*vec2(.17,.19)).rgb;
		c*=.56+dot(block,vec3(.32,.50,.18))*.99;
	}
	ALBEDO=c; EMISSION=c*.11; METALLIC=metal; ROUGHNESS=.76-metal*.34;
}

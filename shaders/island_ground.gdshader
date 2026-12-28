shader_type spatial;
render_mode cull_back;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float grain(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	vec2 u=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),u.x),u.y);
}
void fragment() {
	float n=grain(UV*3.5)*0.65+grain(UV*19.0)*0.35;
	ALBEDO = COLOR.rgb*(0.78+0.35*n);
	ROUGHNESS=0.96;
}

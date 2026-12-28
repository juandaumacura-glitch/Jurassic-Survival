shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 deep_color : source_color = vec4(0.035,0.25,0.31,1.0);
uniform vec4 shallow_color : source_color = vec4(0.09,0.48,0.46,1.0);
varying vec3 world_pos;
void vertex() {
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	float a=sin(world_pos.x*0.63 + world_pos.z*0.37 + TIME*1.2);
	float b=sin(world_pos.x*0.22-world_pos.z*0.93+TIME*0.75);
	float c=sin(world_pos.x*1.7 + world_pos.z*0.8 - TIME*1.5);
	float ripples=0.5+0.5*(0.55*a+0.30*b+0.15*c);
	float fresnel=pow(1.0-max(dot(normalize(NORMAL),normalize(VIEW)),0.0),3.0);
	ALBEDO=mix(deep_color.rgb, shallow_color.rgb, ripples*0.65+fresnel*0.35);
	NORMAL=normalize(NORMAL+vec3(0.035*a,0.035*b,0.0));
	ROUGHNESS=0.31;
	SPECULAR=0.55;
	METALLIC=0.06;
}

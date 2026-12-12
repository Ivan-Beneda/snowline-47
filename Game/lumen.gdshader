shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;

uniform vec3 tint=vec3(.8,1.,.8);
uniform float gain=1.0;
varying float travel;
varying float face_weight;
void vertex() {
	travel=clamp(VERTEX.y/52.+.5,.0,1.);
	vec3 p=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 normal=normalize(MODELVIEW_NORMAL_MATRIX*NORMAL);
	face_weight=.5+.5*abs(dot(normal,normalize(p)));
}
void fragment() {
	float rim=clamp(face_weight,.0,1.);
	float fall=pow(1.-travel,3.);
	ALBEDO=tint;
	ALPHA=.22*gain*rim*fall;
}

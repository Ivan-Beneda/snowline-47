shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;

uniform vec4 halo : source_color = vec4(1.,.51,.1,.78);
uniform float core=.4;
uniform float gain=.62;

void vertex() {
	MODELVIEW_MATRIX=VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
	float r=length(UV-.5)*2.;
	float body=pow(clamp(1.-r,0.,1.),3.);
	float spot=exp(-r*r*144.);
	float res=body+core*spot;
	float spread=pow(clamp(1.-abs(UV.y-.5)*88.,0.,1.),2.)*(1.-smoothstep(.0,.68,r));
	ALBEDO=halo.rgb;
	ALPHA=gain*halo.a*min(1.0,(res+.22*core*spread))*smoothstep(.24,2.4,-VERTEX.z);
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;

uniform float time_s=0.;
uniform float intensity=.8;
varying float alpha;
void vertex(){
	vec3 centre=MODEL_MATRIX[3].xyz;
	float r=INSTANCE_CUSTOM.x;
	float wind=.58+.74*INSTANCE_CUSTOM.y;
	vec3 offset=centre+vec3(wind*time_s+.88*sin(time_s*.98+r*34.), -time_s*(.88+1.01*r),-.37*time_s-.63*cos(time_s*r));
	vec3 size=vec3(42.,26.,42.);
	vec3 d=mod(offset-CAMERA_POSITION_WORLD+size*.5,size)-size*.5;
	d+=CAMERA_POSITION_WORLD;
	float dist=distance(d,CAMERA_POSITION_WORLD);
	float k=mix(.014,.077,r*r);
	alpha=(.36+r*.56)*intensity*smoothstep(.71,3.8,dist)*(1.-smoothstep(15.,21.,dist));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(d,1.));
	VERTEX*=k;
}
void fragment(){
	float r=length((UV-.5)*2.);
	ALBEDO=vec3(.887,.944,1.);
	ALPHA=alpha*(1.-smoothstep(.37,.95,r));
}

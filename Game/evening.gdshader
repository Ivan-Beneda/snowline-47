shader_type sky;
render_mode disable_fog;

uniform float dusk : hint_range(0,1) = .15;
uniform float curtain : hint_range(0,1) = .2;
uniform float morning : hint_range(0,1) = .0;
uniform vec3 sun = vec3(.51,.28,-.83);
uniform float bearing = .0;
uniform float tide = .0;

float dice(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.10310,.11369,.13787));
	v+=dot(v, v.yzx+17.71);
	return fract((v.x+v.y)*v.z);
}
float saw(float x) {return 1.0-abs(2.*fract(x)-1.0);}
float ridge(float x,float layer) {
	return .013+.035*layer+.061*saw(x*4.+layer)+.112*saw(x*1.88+1.79*layer)
		+.027*saw(x*12.7+layer)+.009*saw(x*32.2+layer*.37)+.005*saw(x*66.);
}
void sky() {
	vec3 d=EYEDIR;
	float y=d.y;
	float a=atan(d.x,-d.z)+bearing;
	vec3 light=normalize(sun);
	float dist=distance(d,light);
	vec3 zenith=mix(vec3(.045,.157,.362),vec3(.022,.035,.122),dusk);
	vec3 haze=mix(vec3(.99,.647,.508),vec3(.193,.341,.604),dusk);
	vec3 upper=mix(vec3(.345,.456,.675),vec3(.051,.093,.234),dusk);
	// Looking back along the valley, a distinct cold morning builds from
	// the eastern ridge. The position follows the journey, never wall time.
	zenith=mix(zenith,vec3(.039,.201,.327),morning);
	upper=mix(upper,vec3(.265,.584,.672),morning);
	haze=mix(haze,vec3(1.,.693,.472),morning);
	vec3 bg=mix(haze,upper,smoothstep(.02,.46,y));
	bg=mix(bg,zenith,smoothstep(.2,.82,y));
	vec2 st=vec2(atan(d.x,d.z),asin(clamp(y,-.999,.999)))*115.;
	float id=dice(floor(st));
	bg+=smoothstep(.979,1.,id)*(1.-smoothstep(.02,.16,length(fract(st)-.5)))*(.17+.86*dusk)*smoothstep(.14,.36,y);
	float arcs=y-.365-.079*sin(3.*a+tide)-.059*sin(7.*a+.4+tide)-.012*sin(22.*a);
	float ribbons=smoothstep(-.03,.026,arcs)*exp(-max(0.,arcs)*10.0);
	float threads=.68+.3*sin(235.*a-15.*y+4.*tide)+.1*sin(770.*a);
	bg+=curtain*threads*ribbons*mix(vec3(.04,.72,.56),vec3(.411,.32,.721),smoothstep(.05,.21,arcs));
	float band=.214+.022*sin(7.*a)+.009*sin(18.*a+.9);
	bg=mix(bg,vec3(1.,.689,.498),morning*.41*exp(-abs(y-band)*48.)*(.54+.46*sin(13.*a+2.10)));
	float cli=.343+.07*sin(5.*a+.96)+.018*sin(19.*a)+.004*sin(73.*a)-y;
	bg=mix(bg,haze,.245*smoothstep(-.009,.0,cli)*(1.-smoothstep(.0,.084,cli)));
	bg+=mix(vec3(.48,.262,.111),vec3(.14,.22,.33),dusk)*exp(-max(dist-.023,.0)*5.);
	bg=mix(bg,mix(vec3(1.,.959,.777),vec3(.89,.954,1.),dusk),1.-smoothstep(.047,.048,dist));
	for(int i=2;i>=0;i--){
		float j=float(i);
		float u=a+.311*j;
		float h=ridge(u,j)-(.03*(2.-j));
		float t=u+(h-y)*(.588-.091*sin(u*13.+j));
		float slope=ridge(t,j)-ridge(t+.005,j);
		float frost=.23+.021*sin(u*7.+j)+.021*saw(25.*u-3.*y)-.097*saw(3.41*u+y*3.);
		float face=step(0.,slope+.00012*sin(214.*u));
		vec3 rock=mix(vec3(.32,.425,.65),vec3(.114,.176,.316),dusk);
		vec3 snow=mix(vec3(.845,.84,.945),vec3(.326,.424,.624),dusk);
		vec3 m=mix(rock,snow,.52*step(frost+.012*saw(18.*u-24.*y),y));
		m=mix(m,haze,.125*j+.149*face+.22*(1.-smoothstep(.0,.14,y)));
		bg=mix(bg,m,1.-smoothstep(h-.001,h+.001,y));
	}
	vec3 valley=mix(vec3(.641,.678,.771),vec3(.175,.268,.432),dusk);
	COLOR=mix(valley,bg,smoothstep(-.12,.104,y));
}

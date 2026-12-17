shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float phase = 0.0;
uniform float speed = 0.0;
uniform float drift = 0.0;
uniform bool mantle = true;
uniform bool heavy = false;
uniform bool lancer = false;
uniform bool lining = false;
uniform float flash = 0.0;

// A second, narrow pennant is sewn under the mantle. The folds are
// continuous at the clasp and travel towards the free end of the cloth.
vec3 fold(vec2 uv) {
	float t=uv.y;
	float x=uv.x*2.0-1.0;
	float s = phase-(lining?0.26:0.0);
	float spread=mix(0.219,0.711,smoothstep(-0.1,0.94,t));
	if (!mantle) spread = heavy ? spread*0.8 : spread*0.31;
	float u = t*(1.0+smoothstep(0.66,1.0,t)*(0.084*cos(x*7.9)+0.031*cos(19.2*x+0.6)-0.029*sin(x*9.1)));
	float ripple=sin(t*7.55-s*4.2+x*1.45);
	float gust=sin(t*4.9-s*2.6+x*2.7+0.1);
	float sweep=drift+0.23*sin(s*2.4-t*4.0);
	float ridge=0.032*cos(9.0*x+0.84*gust)+0.015*sin(x*17.0+t*4.0);
	float w=spread*x+u*u*sweep-u*0.295;
	float down=mix(0.97,0.585,speed);
	if (!mantle && !heavy) down*=0.42;
	float y=0.591-u*down+u*(0.155*ripple+0.073*gust+0.083*x*x);
	y+=ridge*(0.74+u*1.65)+0.103*sin(4.6*t);
	float z=0.125+u*mix(1.22,1.58,speed)+ridge*0.89-0.055*x*x;
	if (!mantle) {
		z*=heavy ? 0.68 : 0.71;
	} else {
		// A taut diamond of cloth stretches between both clasps. Folds
		// originate at the shoulders and travel out along the cut edges.
		float shoulder=smoothstep(0.01,0.53,t);
		float tips=smoothstep(0.57,0.965,t);
		float side=abs(x);
		float edge=smoothstep(0.30,0.94,side);
		float a=sin(11.3*x-2.8*t+gust*0.58);
		float fold_ridge=(a+0.42*sin(21.4*x+2.8*t+0.57*gust));
		float turn=0.65*shoulder+0.08*tips;
		float width=mix(0.229,0.65,smoothstep(-0.02,0.79,t));
		w=width*x*cos(turn)-u*(0.275-u*sweep*0.65);
		y=0.581-u*(0.66-speed*0.346)-x*width*sin(turn);
		y+=0.07*sin(t*5.6)+0.093*t*gust+0.21*tips*ripple;
		y+=0.074*fold_ridge*(0.64*edge+tips+0.26*(1.0-shoulder));
		y+=x*x*0.077*t;
		z=0.136+u*mix(1.32,1.51,speed)-0.13*x*shoulder;
		z+=0.034*fold_ridge*(edge+tips+0.42*(1.0-shoulder));
		z-=0.049*x*x*(1.0-shoulder);
		if (lining) {
			w=w*0.71-0.067-u*0.154;
			y-=0.043+u*(0.24+0.047*gust);
			z+=-0.046+u*0.06;
		}
	}
	return vec3(w,y,z);
}

void vertex() {
	vec3 p=fold(UV);
	VERTEX=p;
	vec3 tx = fold(UV+vec2(0.001,0.0))-p;
	vec3 ty = fold(UV+vec2(0.0,0.001))-p;
	NORMAL=normalize(cross(ty,tx));
}

float star(vec2 q, float d) {
	vec2 p=abs(q)/d;
	return max(p.x,p.y)+6.7*min(p.x,p.y);
}

float stitch(float d,float width) {
	float aa=clamp(0.61*fwidth(d),0.0001,0.012);
	return 1.0-smoothstep(width-aa,width+aa+0.0001,abs(d));
}

void fragment() {
	vec2 p=UV;
	float x=p.x*2.0-1.0;
	float t=p.y;
	float v=sin(9.0*x+0.9*sin(t*3.0-phase*2.0));
	vec3 cloth=mantle?mix(vec3(0.016,0.034,0.297),vec3(0.059,0.123,0.637),v*0.44+0.56):
		mix(vec3(0.28,0.009,0.034),vec3(0.8,0.034,0.033),v*0.44+0.56);
	if (lancer || heavy) cloth = mix(vec3(0.53,0.423,0.32),vec3(0.981,0.887,0.738),v*0.44+0.56);
	cloth*=1.0-t*0.37;
	if (lining) cloth*=0.54;
	float fringe=min(min(p.x,1.0-p.x),1.0-p.y);
	float gilt=stitch(fringe-0.026,0.0052);
	gilt=max(gilt,stitch(fringe-0.013,0.0018));
	float hem=abs(x)-0.88-0.041*sin(t*19.0);
	gilt=max(gilt,stitch(hem,0.003));
	float shine=0.0;
	if (mantle && !lining) {
		// Foreshorten and rotate the woven emblem to follow the grain.
		vec2 fabric=p-vec2(0.577,0.457);
		vec2 q=vec2(0.54*fabric.x-1.29*fabric.y,0.88*fabric.x+0.52*fabric.y);
		float compass=star(q,0.228);
		vec2 r=vec2(q.x+q.y,q.x-q.y)*0.7071;
		float ray=star(r,0.115);
		float print_d=min(compass,ray);
		float star_line=1.0-smoothstep(0.895,1.045,print_d);
		gilt=max(gilt,star_line);
		gilt=max(gilt,stitch(length(q)-0.058,0.0022));
		gilt=max(gilt,stitch(max(abs(q.x),abs(q.y))+1.26*min(abs(q.x),abs(q.y))-0.074,0.0015));
		shine=star_line*step(0.0,q.x*q.y)*0.95;
		float secondary=star(vec2(abs(x)*0.42-0.251,t-0.774),0.058);
		float tertiary=star(vec2(abs(x)*0.42-0.26,t-0.234),0.033);
		gilt=max(gilt,1.0-smoothstep(0.88,1.12,min(secondary,tertiary)));
		// A fine offset comet and dotted orbit repeat the arena's hour markings.
		float comet=abs(x)-pow(max(0.0,t-0.54)*2.53,1.31);
		gilt=max(gilt,stitch(comet,0.0038)*step(0.54,t));
		gilt=max(gilt,stitch(comet+0.039,0.0025)*step(0.59,t)*smoothstep(0.45,0.65,sin(t*177.0)));
		float spark_d=length(vec2((abs(x)-0.668)*0.39,t-0.39));
		gilt=max(gilt,stitch(spark_d,0.008));
		float chain=length(vec2((abs(x)-0.531)*0.39,t-0.314));
		gilt=max(gilt,stitch(chain,0.005));
		float bead=star(vec2(fract((t+0.01)*6.0)-0.5,hem*3.0),0.127);
		gilt=max(gilt,1.0-smoothstep(0.93,1.1,bead));
	}
	vec3 gold=mix(vec3(0.932,0.669,0.35),vec3(1.0,0.93,0.64),shine);
	ALBEDO=mix(cloth,gold,gilt);
	ROUGHNESS=mix(0.57,0.34,gilt);
	METALLIC=gilt*0.28;
	float velvet=pow(1.0-clamp(dot(normalize(VIEW),NORMAL),0.0,1.0),3.0);
	vec3 sheen=vec3(0.16,0.18,0.32)*velvet;
	EMISSION=ALBEDO*(0.105+gilt*0.405)+sheen+vec3(1.0,0.87,0.59)*flash;
}

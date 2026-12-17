// ---------------- IMMINENCE Events library (added before every style of the Events pack) ----------------
// choice helpers: a dropdown made with {"steps":[...]} sends (k+.5)/n, so opt(v,n) gives back k.
int opt(float v,int n){return int(clamp(floor(v*float(n)),0.,float(n-1)));}
// a dropdown made with {"ints":[a,b]} sends (n-a)/(b-a): irange(v,a,b) gives back n.
float irange(float v,float a,float b){return floor(mix(a,b,v)+.5);}
// seconds per beat, from Arena's tempo (frames per beat x seconds per frame)
float secPerBeat(){return clamp(uFPB*uDT,.12,4.);}
// seconds since this clip started playing (the clock restarts when a stopped clip is launched again)
float sinceLaunch(){return uFresh*uDT;}
float bphase(float per){return fract(uBeats/per);}
float bindex(float per){return floor(uBeats/per);}
// Flash envelope every `per` beats. With safe on (the default everywhere) flashes never come faster than
// 3 per second, whatever the tempo: the period is stretched to the next whole multiple of `per` beats.
float safePer(float per,float safe){
  if(safe<.5)return per;
  float minBeats=(1./3.)/secPerBeat();
  return per*max(1.,ceil(minBeats/per-1e-3));
}
float flashEnv(float per,float decay,float safe){
  float P=safePer(per,safe);float ph=fract(uBeats/P);
  return exp(-ph*P*secPerBeat()*decay);
}
// shapes (signed distances, negative inside)
float sdCircle(vec2 p,float r){return length(p)-r;}
float sdBox(vec2 p,vec2 b){vec2 d=abs(p)-b;return length(max(d,0.))+min(max(d.x,d.y),0.);}
float sdSeg(vec2 p,vec2 a,vec2 b){vec2 pa=p-a,ba=b-a;float h=clamp(dot(pa,ba)/max(dot(ba,ba),1e-9),0.,1.);return length(pa-ba*h);}
float sdStar(vec2 p,float r,float n,float m){
  float an=PI/n,en=PI/m;vec2 acs=vec2(cos(an),sin(an)),ecs=vec2(cos(en),sin(en));
  float bn=mod(atan(p.x,p.y),2.*an)-an;p=length(p)*vec2(cos(bn),abs(sin(bn)));
  p-=r*acs;p+=ecs*clamp(-dot(p,ecs),0.,r*acs.y/ecs.y);return length(p)*sign(p.x);}
float sdHeart(vec2 p){p.x=abs(p.x);p.y+=.6;
  if(p.y+p.x>1.)return sqrt(dot(p-vec2(.25,.75),p-vec2(.25,.75)))-sqrt(2.)/4.;
  return sqrt(min(dot(p-vec2(0.,1.),p-vec2(0.,1.)),dot(p-.5*max(p.x+p.y,0.),p-.5*max(p.x+p.y,0.))))*sign(p.x-p.y);}
float sdHex(vec2 p,float r){const vec3 k=vec3(-.866025404,.5,.577350269);p=abs(p);p-=2.*min(dot(k.xy,p),0.)*k.xy;
  p-=vec2(clamp(p.x,-k.z*r,k.z*r),r);return length(p)*sign(p.y);}
// soft line / glow from a distance, w in picture units
float lineAA(float d,float w){float px=1.5/uRes.y;return smoothstep(w+px,w-px,abs(d));}
float fillAA(float d){float px=1.5/uRes.y;return smoothstep(px,-px,d);}
float glow(float d,float w){return exp(-max(d,0.)/max(w,1e-4));}
// seven-segment digits (0..9), p in a box 0.5 wide and 1 tall centred on 0, w = stroke
float sdDigit(vec2 p,int n,float w){
  // segment bits: a b c d e f g
  int bits=n==0?0x7E:n==1?0x30:n==2?0x6D:n==3?0x79:n==4?0x33:n==5?0x5B:n==6?0x5F:n==7?0x70:n==8?0x7F:0x7B;
  float d=1e3;float x=.22,y=.45,g=.04;
  if((bits&0x40)!=0)d=min(d,sdSeg(p,vec2(-x+g,y),vec2(x-g,y)));
  if((bits&0x20)!=0)d=min(d,sdSeg(p,vec2(x,y-g),vec2(x,g)));
  if((bits&0x10)!=0)d=min(d,sdSeg(p,vec2(x,-g),vec2(x,-y+g)));
  if((bits&0x08)!=0)d=min(d,sdSeg(p,vec2(-x+g,-y),vec2(x-g,-y)));
  if((bits&0x04)!=0)d=min(d,sdSeg(p,vec2(-x,-g),vec2(-x,-y+g)));
  if((bits&0x02)!=0)d=min(d,sdSeg(p,vec2(-x,y-g),vec2(-x,g)));
  if((bits&0x01)!=0)d=min(d,sdSeg(p,vec2(-x+g,0.),vec2(x-g,0.)));
  return d-w;
}
// a whole number with nd digits (leading zeros), p: digit height 1, centred
float sdNumber(vec2 p,float v,int nd,float w){
  float d=1e3;v=max(floor(v+.0001),0.);float W=.62;
  for(int i=0;i<6;i++){if(i>=nd)break;
    float place=pow(10.,float(nd-1-i));int dg=int(mod(floor(v/place),10.));
    vec2 q=p-vec2((float(i)-float(nd-1)*.5)*W,0.);d=min(d,sdDigit(q,dg,w));}
  return d;
}
// the Word box (IM_TEXT): samples the typed word into a box centred at c with height h; 0 outside
float wordAt(vec2 p,vec2 c,float h){
  float ar=4.;vec2 tp=vec2((p.x-c.x)/(h*ar)+.5,(p.y-c.y)/h+.5);
  float inb=step(0.,tp.x)*step(tp.x,1.)*step(0.,tp.y)*step(tp.y,1.);
  return textureLod(uText,tp,0.).r*inb;
}
// colour
vec3 aces(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
vec3 gold(float t){return mix(mix(vec3(.30,.18,.05),vec3(.86,.62,.24),smoothstep(0.,.55,t)),vec3(1.,.93,.70),smoothstep(.55,1.,t));}
vec3 screenB(vec3 a,vec3 b){return 1.-(1.-a)*(1.-b);}
float grainN(vec2 uv){return h21(uv*uRes+fract(uTime*7.1)*vec2(113.,71.))-.5;}
// smooth noise in 3D-ish (2D noise animated)
float fbmT(vec2 p,float t){return fbm(p+vec2(t*.13,-t*.09))*.6+fbm(p*1.9-vec2(t*.07,t*.11))*.4;}
vec2 warp(vec2 p,float t,float a){return p+a*vec2(fbm(p*1.3+t*.1)-.5,fbm(p*1.3+vec2(5.2,1.3)-t*.1)-.5);}
// ---------------------------------------------------------------------------------------------------------

// pow(x,2.) / pow(x,3.) in style code are rewritten to these by the generator (exact for negative x too)
float pw2(float x){return x*x;} vec2 pw2(vec2 x){return x*x;} vec3 pw2(vec3 x){return x*x;} vec4 pw2(vec4 x){return x*x;}
float pw3(float x){return x*x*x;} vec2 pw3(vec2 x){return x*x*x;} vec3 pw3(vec3 x){return x*x*x;} vec4 pw3(vec4 x){return x*x*x;}

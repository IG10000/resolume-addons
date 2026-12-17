@family {"family":"Kaleido","fid":"IEKA","name":"IM Kaleido","kind":"effect","group":"Kaleido & Mirror","desc":"IMMINENCE: ten mirror worlds built from your clip: classic kaleidoscope, quad mirror, prism facets, mandala rings, kaleido tunnel, hex mirror, log spiral, folded grid, crystal folds and a dreamy bloom kaleido, all locked to the beat."}
@common
// ---- Kaleido helpers (prefix ka) ----
// mirror-repeat a uv so sampling never hits a hard edge
vec2 kaMir(vec2 uv){return 1.-abs(1.-mod(uv,2.));}
vec3 kaS(vec2 uv,float lod){return textureLod(uSrc,kaMir(uv),lod).rgb;}
vec2 kaUV(vec2 q){return q/aspect()+.5;}
// fold into n mirrored wedges; e = distance (picture units) to the nearest mirror line
vec2 kaFold(vec2 p,float n,out float e){float a=atan(p.y,p.x);float r=length(p);float s=TAU/n;a=mod(a,s);a=abs(a-s*.5);
  e=r*sin(min(a,s*.5-a));return r*vec2(cos(a),sin(a));}
// eased step that turns once per bar: total turns so far (smooth over the first quarter of the bar)
float kaBarTurn(float per){float b=uBeats/per;float f=fract(b);return floor(b)+smoothstep(0.,.25,f);}
// slow wandering offset so the mirrored picture keeps flowing
vec2 kaDrift(float sp){float t=tmod(sp,6283.19);return vec2(sin(t*.13)+.5*sin(t*.071),cos(t*.11)+.5*sin(t*.093+1.))*.12;}
vec3 kaGlowCol(float h){return h<.02?vec3(1.,.95,.85):hsv(h,.55,1.);}
@style {"id":"ka-classic","label":"Kaleido Classic","desc":"The classic kaleidoscope: your clip mirrored into wedges that slowly spin and flow, twisting a step on every bar and punching on the kick.","events":[2,3,19,20,1],"weight":"light","params":[["Segments",3,{"ints":[3,16]}],["Spin",0.3],["Zoom",0.62],["Beat twist",0.4],["Mirror lines",0.2],["Line colour",0.0],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,3.,16.);
  float ang=tmod(mix(0.,.25,uP1),TAU)+kaBarTurn(4.)*uP3*TAU/n;
  p=rot(ang)*p;
  float z=mix(1.8,.45,uP2)*(1.-kick()*.06);
  float e;vec2 q=kaFold(p,n,e);
  q=rot(-ang*.5)*q*z+kaDrift(mix(.2,1.,uP1))*A;
  vec3 c=kaS(kaUV(q),max(log2(z),0.)*.8);
  float px=1./uRes.y;
  c+=kaGlowCol(uP5)*(smoothstep(1.5*px,0.,e)*.6+exp(-e/.01)*.15)*uP4*(1.+kick()*.5);
  return mix(src(uv).rgb,c,uP6);
}
@style {"id":"ka-quad","label":"Mirror Quad","desc":"A four-way (or two-way) mirror whose centre drifts around the picture, with a zoom pulse on the kick: instant symmetry for any clip.","events":[2,3,1,19],"weight":"light","params":[["Mirror",0,{"steps":["Four-way","Left-right","Top-bottom"]}],["Centre X",0.5],["Centre Y",0.5],["Drift",0.3],["Zoom",0.45],["Beat punch",0.4],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int m=opt(uP0,3);
  float z=mix(1.4,.55,uP4)*(1.-kick()*.08*uP5);
  vec2 dr=kaDrift(.6)*uP3*2.;
  vec2 c0=(vec2(uP1,uP2)-.5)*A+dr*A;
  vec2 q=p;
  if(m!=2)q.x=abs(q.x);
  if(m!=1)q.y=abs(q.y);
  q=q*z+c0;
  vec3 c=kaS(kaUV(q),0.);
  float e=m==0?min(abs(p.x),abs(p.y)):m==1?abs(p.x):abs(p.y);
  c*=mix(.85,1.,smoothstep(0.,.006,e));
  return mix(src(uv).rgb,c,uP6);
}
@style {"id":"ka-prism","label":"Prism Facets","desc":"The clip seen through a cut-glass prism: triangular facets each show a shifted slice with rainbow dispersion and bright facet edges, reshuffling on every bar.","events":[2,3,19,7],"weight":"medium","params":[["Facet size",0.45],["Shift",0.5],["Dispersion",0.45],["Edge light",0.3],["Reshuffle every bar",1,"toggle"],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float sc=mix(9.,2.5,uP0);
  vec2 s=vec2(p.x+p.y*.57735,p.y*1.1547)*sc;
  vec2 id=floor(s);vec2 f=fract(s);float tri=step(1.,f.x+f.y);
  vec3 cid=vec3(id,tri);
  float bi=uP4>.5?bindex(4.):0.;float bt=uP4>.5?smoothstep(0.,.3,bphase(4.)):1.;
  vec2 o0=h22(cid.xy*1.7+cid.z*9.1+(bi-1.)*3.3)-.5,o1=h22(cid.xy*1.7+cid.z*9.1+bi*3.3)-.5;
  vec2 o=mix(o0,o1,bt)*uP1*.45;
  float ra=(h21(cid.xy+cid.z*4.+bi)-.5)*uP1*.6;
  vec2 cuv=kaUV(rot(ra)*p+o*A*.5);
  vec2 dd=normalize(o+1e-4)*uP2*.025;
  vec3 c=vec3(kaS(cuv+dd,0.).r,kaS(cuv,0.).g,kaS(cuv-dd,0.).b);
  float e=min(min(f.x,f.y),abs(1.-f.x-f.y)*.7071)/sc;
  float px=1./uRes.y;
  float sh=.85+.3*h21(cid.xy*3.+cid.z);
  c*=sh;
  vec3 ec=hsv(fract(dot(cid,vec3(.13,.21,.5))+uTime*.05),.35,1.);
  c+=ec*(smoothstep(1.4*px,0.,e)*.5+exp(-e/.005)*.2)*uP3*(1.+kick()*.6);
  return mix(src(uv).rgb,c,uP5);
}
@style {"id":"ka-mandala","label":"Mandala Mirror","desc":"Concentric rings, each a kaleidoscope with its own number of mirrors turning the opposite way to its neighbours, edged with fine glowing lines.","events":[19,20,2,4,12],"weight":"medium","params":[["Segments",2,{"ints":[4,12]}],["Rings",0.45],["Spin",0.3],["Ring lines",0.45],["Line colour",0.12],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float r=length(p);
  float rw=mix(.22,.07,uP1);
  float ri=floor(r/rw);float rf=fract(r/rw);
  float n=irange(uP0,4.,12.)+ri*2.;
  float dir=mod(ri,2.)<.5?1.:-1.;
  float ang=tmod(mix(.02,.25,uP2),TAU)*dir*(1.+ri*.15)+kaBarTurn(8.)*TAU/n*dir;
  float e;vec2 q=kaFold(rot(ang)*p,n,e);
  q=q*mix(1.,.6,ri*.1)+vec2(ri*.13,ri*.07)+kaDrift(.3)*A;
  vec3 c=kaS(kaUV(q),.5);
  float px=1./uRes.y;
  float rl=min(rf,1.-rf)*rw;
  vec3 lc=kaGlowCol(uP4);
  c*=.85+.15*smoothstep(0.,.03,rl);
  c+=lc*(smoothstep(1.6*px,0.,rl)*.8+exp(-rl/.008)*.2+smoothstep(1.2*px,0.,e)*.35)*uP3*(1.+kick()*.4);
  return mix(src(uv).rgb,c,uP5);
}
@style {"id":"ka-tunnel","label":"Tunnel Kaleido","desc":"Flies down an endless mirrored tunnel built from the clip, with a twist, depth fog and a glowing vanishing point.","events":[3,2,19,1],"weight":"light","params":[["Segments",3,{"ints":[3,12]}],["Speed",0.4],["Twist",0.3],["Fog",0.5],["Centre glow",0.4],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,3.,12.);
  float r=max(length(p),1e-3);float a=atan(p.y,p.x);
  float dep=.35/r;
  float u=dep+tmod(mix(.05,.8,uP1),64.)+kick()*.03;
  float s=TAU/n;float aa=mod(a+dep*uP2*.6,s);aa=abs(aa-s*.5)/s;
  vec2 tuv=vec2(aa*1.6+.2,u*.5);
  float lod=clamp(log2(dep*2.),0.,4.);
  vec3 c=kaS(tuv,lod);
  float fog=exp(-dep*mix(.0,.45,uP3));
  c*=fog;
  c+=textureLod(uSrc,vec2(.5),6.).rgb*exp(-r/.08)*uP4*2.+vec3(1.,.95,.9)*exp(-r/.03)*uP4*.6;
  return mix(src(uv).rgb,c,uP5);
}
@style {"id":"ka-hex","label":"Hex Mirror","desc":"A honeycomb of six-way mirrors: every hexagon is its own small kaleidoscope, with fine cell lines and a zoom pulse on the kick.","events":[2,3,19,14,10],"weight":"light","params":[["Cell size",0.45],["Spin",0.25],["Cell lines",0.4],["Line colour",0.55],["Beat punch",0.4],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float sc=mix(9.,2.2,uP0)*(1.+kick()*.05*uP4);
  vec2 P=p*sc;
  vec2 R=vec2(1.,1.7320508);vec2 H=R*.5;
  vec2 a=mod(P,R)-H,b=mod(P-H,R)-H;vec2 g=dot(a,a)<dot(b,b)?a:b;
  vec2 id=P-g;
  float ang=tmod(mix(0.,.3,uP1),TAU)+kaBarTurn(4.)*PI/6.;
  float e;vec2 q=kaFold(rot(ang)*g,6.,e);
  vec3 c=kaS(kaUV(q/sc*2.2+kaDrift(.4)*A),.5);
  float hd=-sdHex(rot(PI/6.)*g,.5);
  float px=sc/uRes.y;
  c*=.8+.2*smoothstep(0.,.08,hd);
  c+=kaGlowCol(uP3)*(smoothstep(1.6*px,0.,hd)*.8+exp(-hd/.04)*.15)*uP2*(1.+kick()*.5);
  return mix(src(uv).rgb,c,uP5);
}
@style {"id":"ka-spiral","label":"Spiral Mirror","desc":"A log-spiral kaleidoscope: mirrored arms curl inward forever and keep zooming toward the centre, hypnotic for drops and breakdowns.","events":[3,2,19],"weight":"light","params":[["Arms",2,{"ints":[2,10]}],["Curl",0.5],["Speed",0.35],["Zoom",0.5],["Centre shade",0.5],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float r=max(length(p),1e-4);float a=atan(p.y,p.x)/TAU;
  float n=irange(uP0,2.,10.);
  float lr=log(r);
  float t=tmod(mix(.03,.4,uP2),1024.);
  float u=a*n+lr*mix(0.,2.5,uP1)-t*.5;
  float v=lr*mix(.4,1.2,uP3)-t;
  float um=abs(fract(u*.5)*2.-1.);
  vec2 suv=vec2(um*.8+.1,v*.35);
  vec3 c=kaS(suv,clamp(-log2(r*6.),0.,4.));
  c*=mix(1.,smoothstep(0.,.25,r),uP4);
  return mix(src(uv).rgb,c,uP5);
}
@style {"id":"ka-foldgrid","label":"Fold Grid","desc":"The clip folded into a grid of mirrored tiles, gently tilted, with fine gaps; the whole grid slides one tile on every bar.","events":[2,3,14,19,10],"weight":"light","params":[["Tiles",1,{"ints":[2,8]}],["Tilt",0.15],["Gaps",0.3],["Beat slide",0.5],["Zoom",0.5],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,2.,8.);
  p=rot((uP1-.5)*.8)*p;
  float sl=kaBarTurn(4.)*uP3;
  vec2 g=p*n/mix(1.4,.7,uP4)+vec2(sl,sl*.5);
  vec2 fm=kaMir(g);
  vec3 c=kaS(vec2(.5+(fm.x-.5)/A.x,fm.y),.3);
  vec2 fg=fract(g);float e=min(min(fg.x,1.-fg.x),min(fg.y,1.-fg.y));
  float px=n*1.5/uRes.y;
  float gw=uP2*.04;
  c*=smoothstep(gw,gw+px,e);
  c+=vec3(1.)*smoothstep(gw+px*1.5,gw,e)*step(gw,e+px)*uP2*.15*(1.+kick());
  return mix(src(uv).rgb,c,uP5);
}
@style {"id":"ka-crystal","label":"Crystal Mirror","desc":"The clip folded again and again like light inside a crystal: sharp angular mirror worlds with sparkling fold lines that re-cut on the beat.","events":[19,2,3,7],"weight":"medium","params":[["Folds",2,{"ints":[2,6]}],["Angle",0.4],["Scale",0.5],["Sparkle lines",0.45],["Motion",0.35],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,2.,6.);
  float t=tmod(mix(.02,.2,uP4),TAU*100.);
  float an=mix(.2,1.2,uP1)+sin(t)*.15+kaBarTurn(8.)*.35;
  float sc=mix(1.05,1.45,uP2);
  float e=1e3;
  vec2 off=vec2(.18,.12)+.04*vec2(sin(t*1.3),cos(t*.9));
  for(int i=0;i<6;i++){
    if(float(i)>=n)break;
    p=abs(p)-off;
    p=rot(an)*p;
    p*=sc;
    e=min(e,abs(p.x)/pow(sc,float(i+1)));
  }
  float zs=pow(sc,n);
  vec3 c=kaS(kaUV(p/zs*1.6+kaDrift(.5)*A),.4);
  float px=1./uRes.y;
  float sp=.6+.8*vnoise(uv*A*30.+t*20.);
  c+=vec3(.9,.95,1.)*(smoothstep(1.5*px,0.,e)*.7+exp(-e/.004)*.25)*sp*uP3*(1.+kick()*.6);
  return mix(src(uv).rgb,c,uP5);
}
@style {"id":"ka-bloom","label":"Bloom Kaleido","desc":"A soft, dreamy kaleidoscope: mirrored colour melts into a warm bloom with a slow shifting hue, made for ambient moments and first dances.","events":[19,4,2,12,16],"weight":"medium","params":[["Segments",3,{"ints":[3,12]}],["Bloom",0.6],["Hue drift",0.3],["Spin",0.2],["Softness",0.3],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,3.,12.);
  float ang=tmod(mix(0.,.15,uP3),TAU);
  float e;vec2 q=kaFold(rot(ang)*p,n,e);
  q=rot(-ang*.3)*q*.8+kaDrift(.25)*A;
  vec2 k=kaUV(q);
  float sl=mix(.5,2.5,uP4);
  vec3 c=kaS(k,sl);
  vec3 b=kaS(k,sl+2.5)*.55+kaS(k,sl+4.)*.45;
  vec3 bb=max(b-.06,0.)*1.8;
  c=mix(c,b,.2*uP4);c=c*c*1.6+bb*uP1*1.4*(1.+kick()*.3);
  c=hue(c,tmod(mix(0.,.6,uP2),TAU));
  c=1.-exp(-c*1.3);
  c+=vec3(1.,.9,.8)*exp(-length(p)/.25)*.08*uP1;
  return mix(src(uv).rgb,c,uP5);
}

@family {"family":"Luxury","fid":"IELX","name":"IM Luxury","kind":"source","group":"Luxury & Gala","desc":"IMMINENCE: gold, silk, marble, crystal and pearl backdrops for weddings, galas, fashion shows and private parties."}
@common
float lxSq(float x){return x*x;}
// metal ramps: 0 gold, 1 rose gold, 2 champagne, 3 silver
vec3 lxMetal(float t,int m){
  t=clamp(t,0.,1.);vec3 a,b,c;
  if(m==0){a=vec3(.30,.18,.05);b=vec3(.86,.62,.24);c=vec3(1.,.93,.70);}
  else if(m==1){a=vec3(.32,.13,.10);b=vec3(.88,.54,.46);c=vec3(1.,.89,.84);}
  else if(m==2){a=vec3(.27,.21,.12);b=vec3(.88,.77,.54);c=vec3(1.,.97,.88);}
  else {a=vec3(.13,.14,.16);b=vec3(.62,.65,.70);c=vec3(.97,.98,1.);}
  return mix(mix(a,b,smoothstep(0.,.55,t)),c,smoothstep(.55,1.,t));
}
vec3 lxFinish(vec3 c,vec2 uv){c=aces(max(c,0.));return max(c+grainN(uv)*.010,0.);}
// four-point star glint with soft diagonals; d in the same units as s (s = size)
float lxStar(vec2 d,float s){
  float r=length(d)/s;
  float core=exp(-r*r*60.)+exp(-r*9.)*.25;
  vec2 a=abs(d)/s;
  float cr=exp(-a.x*70.)*exp(-a.y*2.4)+exp(-a.y*70.)*exp(-a.x*2.4);
  vec2 e=abs(rot(.785398)*d)/s;
  float dg=(exp(-e.x*90.)*exp(-e.y*6.)+exp(-e.y*90.)*exp(-e.x*6.))*.35;
  return core+cr+dg;
}
vec3 lxRainbow(float t){return .55+.45*cos(TAU*(t+vec3(0.,.33,.67)));}
@style {"id":"lx-bokeh","label":"Gold Bokeh","desc":"Layers of soft out-of-focus gold light discs drift across a warm dark backdrop, with fine glints twinkling in front.","events":[4,7,8,17],"weight":"medium","params":[["Density",0.5],["Bokeh size",0.5],["Drift",0.35],["Metal",0,{"steps":["Gold","Rose gold","Champagne","Silver"]}],["Backdrop",0.6],["Sparkle",0.5],["Beat shimmer",0.35]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int m=opt(uP3,4);float k=kick()*uP6;
  float t=uTime*mix(.01,.09,uP2);
  vec3 col=lxMetal(.3,m)*.05*uP4;
  col+=lxMetal(.55,m)*.26*uP4*exp(-dot(p*vec2(.65,1.3),p*vec2(.65,1.3))*2.2);
  col*=.65+.7*fbm(p*1.3+vec2(t*.6,0.));
  for(int L=0;L<3;L++){
    float z=float(L)*.5;
    float sc=mix(9.,3.,z)/mix(.6,1.6,uP1);
    vec2 q=p*sc+vec2(t*sc*mix(.5,1.2,z),sin(t*.8+float(L)*2.)*.4)+float(L)*17.3;
    vec2 b=floor(q);
    for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
      vec2 id=b+vec2(i,j);vec2 s=id+float(L)*41.7;
      float h=h21(s);if(h>mix(.12,.7,uP0))continue;
      vec2 c=id+.5+(h22(s+3.1)-.5)*.7+vec2(sin(uTime*.3+h*20.),cos(uTime*.23+h*13.))*.1;
      float r=mix(.24,.6,h21(s+7.7));
      vec2 d=q-c;
      float hx=max(abs(d.x)*.866+abs(d.y)*.5,abs(d.y));
      float dd=mix(length(d),hx,.3)/r;
      float soft=mix(.05,.22,z)+sc*1.5/uRes.y/r;
      float body=smoothstep(1.,1.-soft,dd);
      float rim=smoothstep(.55,1.,dd)*body;
      float tex=.85+.15*vnoise(d*9./r+h*40.);
      float br=mix(.25,1.,h21(s+2.2))*(.8+.2*sin(uTime*mix(.4,1.6,h)+h*30.));
      vec3 tone=lxMetal(mix(.5,1.,h21(s+5.5)),m);
      col+=tone*(body*.42*tex+rim*.38)*br*mix(.55,1.,z)*(1.+k*.6);
    }
  }
  // fine glints in front
  vec2 g=p*16.;vec2 gb=floor(g);
  for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
    vec2 id=gb+vec2(i,j);float h=h21(id+91.);if(h>.22)continue;
    vec2 c=id+.5+(h22(id+5.)-.5)*.6;
    float tw=pow(max(sin(uTime*mix(.6,1.8,h21(id+2.))+h*80.),0.),14.);
    tw=max(tw,k*step(h,.08));
    col+=lxMetal(.95,m)*lxStar(g-c,1.1)*tw*uP5*.9;
  }
  col*=1.-.25*dot(p,p);
  return lxFinish(col*1.15,uv);
}
@style {"id":"lx-champagne","label":"Champagne Sparkle","desc":"Fine champagne bubbles rise in chains through warm golden liquid while star glints twinkle on the beat.","events":[4,7,17,18],"weight":"medium","params":[["Bubbles",0.6],["Rise speed",0.45],["Sparkle",0.6],["Glint size",0.45],["Warmth",0.5],["Liquid backdrop",0.75],["Beat twinkle",0.45]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick()*uP6;
  vec3 hi=mix(vec3(1.,.92,.68),vec3(1.,.80,.45),uP4);
  float lift=exp(-uv.y*1.5);
  float sw=fbm(vec2(p.x*1.3,uv.y*1.4-uTime*.03));
  vec3 bg=mix(vec3(.05,.035,.012),vec3(.62,.44,.15)*mix(.85,1.15,uP4),lift*(.45+.65*sw));
  float shaft=pow(fbm(vec2(p.x*2.6+uTime*.02,uv.y*.4)),3.)*lift;
  bg+=hi*.35*shaft;
  vec3 col=bg*uP5*1.1;
  for(int L=0;L<3;L++){
    float z=float(L)*.5;
    float sc=mix(44.,16.,z);
    vec2 q=p*sc;q.x+=float(L)*7.31;
    float ci=floor(q.x);float hc=h11(ci*1.37+float(L)*9.1);
    if(hc>mix(.02,.25,uP0))continue;
    q.y-=tmod(mix(.5,3.2,uP1)*mix(.7,1.3,hc)*mix(.55,1.,z),256.);
    vec2 id=vec2(ci,mod(floor(q.y),256.));vec2 f=fract(q)-.5;
    float x0=(hc-.5)*.6+sin(q.y*.6+hc*20.)*.05;
    float ys=mix(-.6,.15,h11(ci*5.1+float(L)));
    float r=mix(.09,.19,h21(id+float(L)))*mix(.55,1.2,clamp((p.y-ys)/.9,0.,1.));
    vec2 d=f-vec2(x0,0.);float l=length(d);
    float px=sc*1.5/uRes.y;
    float body=smoothstep(r+px,r-px,l);
    float rim=body*pow(clamp(l/r,0.,1.),4.);
    float hl=smoothstep(.38*r+px,0.,length(d-vec2(-.3,.35)*r));
    float ex=step(h21(id+3.3),.7)*smoothstep(ys,ys+.08,p.y);
    col+=hi*(rim*.9+hl*1.1+body*.06)*ex*mix(.35,1.,z)*(1.+k*.4);
  }
  vec2 g=p*mix(14.,7.,uP3);vec2 gb=floor(g);
  for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
    vec2 id=gb+vec2(i,j);float h=h21(id+17.);if(h>mix(.1,.4,uP2))continue;
    vec2 c=id+.5+(h22(id+9.)-.5)*.7;
    float tw=pow(max(sin(uTime*mix(.7,2.,h21(id+4.))+h*70.),0.),16.);
    tw=max(tw,k*step(h,.12));
    vec2 d=g-c;
    vec3 tint=mix(vec3(1.,.97,.9),lxRainbow(atan(d.y,d.x)*.3+h*3.),.25);
    col+=tint*lxStar(d,1.)*tw*uP2*1.2;
  }
  col*=1.-.2*dot(p,p);
  return lxFinish(col*1.1,uv);
}
@style {"id":"lx-silk","label":"Silk Drapes","desc":"Flowing shot-silk fabric with deep folds, soft sheen and a second colour that shows in the highlights.","events":[4,7,8,17],"weight":"medium","params":[["Colour",0.97],["Shot colour",0.15],["Fold size",0.5],["Flow speed",0.3],["Sheen",0.6],["Fold depth",0.55],["Beat lift",0.25]]}
float lxN2(vec2 p){return vnoise(p)*.65+vnoise(p*2.07+3.1)*.35;}
float lxSilkH(vec2 q,float t){
  vec2 dir=normalize(vec2(1.,.55));float u=dot(q,dir),v=dot(q,vec2(-dir.y,dir.x));
  float ph=u*2.6+1.8*lxN2(vec2(v*.45+t*.05,t*.08))+.9*sin(v*.9+t*.3);
  float a=.55+.45*lxN2(q*.35+vec2(t*.04,1.7));
  return (sin(ph)+.28*sin(2.*ph+.8))*a+.35*sin(u*.9-v*1.4+t*.21);
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick()*uP6;
  float sc=mix(3.2,1.,uP2);float t=uTime*mix(.08,.9,uP3);
  vec2 q=p*sc+vec2(3.,1.);float e=.006;
  float h=lxSilkH(q,t);
  float hx=(lxSilkH(q+vec2(e,0.),t)-h)/e,hy=(lxSilkH(q+vec2(0.,e),t)-h)/e;
  vec3 N=normalize(vec3(-hx,-hy,mix(5.,1.4,uP5)));
  vec3 L=normalize(vec3(-.5,.6,.65));vec3 H=normalize(L+vec3(0.,0.,1.));
  float dif=max(dot(N,L),0.);
  float nh=max(dot(N,H),0.);
  float broad=pow(nh,5.),spec=pow(nh,60.);
  float sheen=pow(1.-clamp(N.z,0.,1.),1.6);
  vec3 base=hsv(uP0,.9,.45);vec3 shot=hsv(fract(uP0+uP1),.55,1.);
  float cav=smoothstep(-1.2,1.,h);
  vec3 col=base*(.06+.9*dif*dif)*mix(.3,1.,cav);
  col+=mix(base*1.8,shot,.7)*broad*uP4*.8+vec3(1.,.97,.94)*spec*uP4*.7+shot*sheen*.35*uP4*cav;
  col*=(1.+k*.25)*(1.-.3*dot(p,p));
  return lxFinish(col*1.25,uv);
}
@style {"id":"lx-marble","label":"Marble Flow","desc":"Polished veined marble that drifts slowly, with fine gold accents and a soft reflection gliding across the stone.","events":[4,7,8,17],"weight":"medium","params":[["Stone",1,{"steps":["White & grey","Black & gold","Emerald","Rose","Honey onyx"]}],["Scale",0.4],["Drift",0.3],["Veins",0.6],["Gold accents",0.5],["Polish",0.5],["Beat glint",0.2]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int s=opt(uP0,5);float k=kick()*uP6;
  vec3 base,vein,acc;
  if(s==0){base=vec3(.86,.85,.83);vein=vec3(.30,.31,.35);acc=vec3(.85,.62,.26);}
  else if(s==1){base=vec3(.022,.022,.026);vein=vec3(.82,.6,.26);acc=vec3(.9,.88,.84);}
  else if(s==2){base=vec3(.01,.11,.07);vein=vec3(.82,.9,.84);acc=vec3(.92,.72,.32);}
  else if(s==3){base=vec3(.78,.55,.52);vein=vec3(.99,.95,.93);acc=vec3(.62,.34,.30);}
  else {base=vec3(.42,.21,.06);vein=vec3(1.,.86,.55);acc=vec3(.12,.05,.02);}
  float t=uTime*mix(.004,.05,uP2);
  vec2 q=p*mix(.7,2.2,uP1)+vec2(t,t*.35);
  vec2 w=q+1.3*vec2(fbm(q*1.1+vec2(0.,t*.4)),fbm(q*1.1+vec2(5.2,1.3)-t*.3));
  float e=.01;
  float f1=fbm(w*1.1)-.5,f1x=fbm(w*1.1+vec2(e,0.))-.5-f1,f1y=fbm(w*1.1+vec2(0.,e))-.5-f1;
  float d1=abs(f1)/max(length(vec2(f1x,f1y))/e,.45);
  vec2 w2=w*2.6+4.;
  float f2=fbm(w2)-.5,f2x=fbm(w2+vec2(e,0.))-.5-f2,f2y=fbm(w2+vec2(0.,e))-.5-f2;
  float g2=max(length(vec2(f2x,f2y))/e,.6);
  float d2=abs(f2)/g2,d3=abs(f2-.13)/g2;
  float wv=max(mix(.0015,.009,vnoise(w*1.7))*mix(.5,1.4,uP3),.0018);
  float big=exp(-d1/wv)*.95+exp(-d1/(wv*5.))*.03;
  float fine=exp(-d2/max(wv*.5,.0016))*.5*uP3*smoothstep(.3,.6,vnoise(w*1.3+2.));
  float gl=exp(-d3/max(wv*.6,.0016))*smoothstep(.45,.7,vnoise(w*.9+5.));
  float cloud=fbm(w*2.+1.7);
  vec3 c=base*(.78+.4*cloud)+vec3(.05)*smoothstep(.45,.9,cloud)*((s==1||s==2)?1.:0.);
  if(s==4)c=mix(base*.6,vein*.75,smoothstep(.3,.8,cloud))*(.85+.3*sin(f1*20.));
  c=mix(c,vein,clamp(big*.85*uP3*1.4+fine,0.,1.));
  c=mix(c,acc*1.15,clamp(gl*uP4,0.,1.));
  float sweep=exp(-lxSq((p.x*.7+p.y-mod(uTime*.05,3.)*1.6+2.2)/.3));
  c+=vec3(1.,.98,.95)*uP5*(.2*sweep+.08*smoothstep(.0,.6,p.y+.2));
  c+=acc*gl*k*.8;
  c*=1.-.2*dot(p,p);
  return lxFinish(c*1.25,uv);
}
@style {"id":"lx-chandelier","label":"Crystal Chandelier","desc":"Strands of hanging crystal drops sway gently and throw prismatic glints, with rainbow fire on the beat.","events":[4,7,17],"weight":"medium","params":[["Strands",0.5],["Sway",0.35],["Sparkle",0.6],["Rainbow fire",0.5],["Warm light",0.55],["Backdrop",0.5],["Beat sparkle",0.45]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick()*uP6;
  vec3 warm=mix(vec3(.82,.88,1.),vec3(1.,.80,.52),uP4);
  vec3 col=warm*.05*uP5+warm*.3*uP5*exp(-lxSq(p.y-.6)*4.)*exp(-p.x*p.x*1.2);
  // far warm bokeh
  vec2 bq=p*5.;vec2 bb=floor(bq);
  for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
    vec2 id=bb+vec2(i,j);float h=h21(id+3.);if(h>.35)continue;
    vec2 c=id+.5+(h22(id)-.5)*.6;float r=mix(.2,.45,h21(id+1.));
    col+=warm*.12*uP5*smoothstep(r,r*.6,length(bq-c))*(.6+.4*sin(uTime*.5+h*20.));
  }
  for(int L=0;L<3;L++){
    float z=float(L)*.5;
    float sc=mix(16.,6.,z)*mix(1.4,.75,uP0);
    vec2 q=p*sc;q.x+=float(L)*3.7;
    float top=.5*sc+.3;
    float yl=top-q.y;
    float c0=floor(q.x);float px=sc*1.5/uRes.y;
    for(int i=-1;i<=1;i++){
      float ci=c0+float(i);float hs=h11(ci*7.13+float(L)*3.1);
      if(hs>mix(.45,.95,uP0))continue;
      float len=floor(mix(.3,.95,h11(ci*3.7+float(L)*1.9))*sc)+.5;
      if(yl<0.||yl>len+1.)continue;
      float sx=sin(uTime*mix(.35,.8,hs)+hs*20.)*uP1*.05*yl;
      float xs=ci+.5+(hs-.5)*.4+sx;
      float dl=abs(q.x-xs);
      col+=warm*.22*smoothstep(px*1.2,0.,dl-.012)*step(yl,len)*mix(.4,1.,z);
      float n=clamp(floor(yl),0.,len-.5);float ly=yl-n-.5;
      vec2 d=vec2(q.x-xs,-ly);
      bool last=n>len-1.5;
      vec2 sz=last?vec2(.2,.42):vec2(.11,.26);
      float sd=(abs(d.x)/sz.x+abs(d.y)/sz.y-1.)*min(sz.x,sz.y);
      float body=smoothstep(px,-px,sd);
      float fi=step(0.,d.x)+2.*step(0.,d.y);
      float hc=h21(vec2(ci,n)+float(L)*13.);
      float fac=.35+.65*pow(.5+.5*sin(uTime*1.6+fi*1.9+hc*30.),3.);
      vec3 cr=mix(warm,lxRainbow(hc+fi*.2+uTime*.05),uP3*.45)*fac;
      col+=cr*body*mix(.45,1.,z)*1.1+warm*body*smoothstep(-.03,0.,sd)*.6;
      float g=pow(max(sin(uTime*mix(.5,1.4,hc)+hc*60.),0.),30.)*uP2;
      g=max(g,k*step(hc,.25));
      float st=lxStar(d,mix(.9,1.6,z));
      vec3 fire=mix(vec3(1.),lxRainbow(d.x*1.5+hc),uP3*smoothstep(.05,.4,abs(d.x)));
      col+=fire*st*g*mix(.5,1.1,z);
    }
  }
  col*=1.-.22*dot(p,p);
  return lxFinish(col*1.1,uv);
}
@style {"id":"lx-velvet","label":"Velvet Light","desc":"Deep velvet drapes with a rich pile sheen, softly lit by slow-moving pools of warm light.","events":[4,7,8,16],"weight":"light","params":[["Colour",0,{"steps":["Burgundy","Royal blue","Emerald","Purple","Black"]}],["Fold depth",0.6],["Sway",0.3],["Light pools",0.6],["Light warmth",0.6],["Pool speed",0.3],["Beat glow",0.25]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int ci=opt(uP0,5);float k=kick()*uP6;
  vec3 base=ci==0?vec3(.42,.02,.07):ci==1?vec3(.04,.07,.42):ci==2?vec3(.01,.28,.13):ci==3?vec3(.24,.03,.36):vec3(.05,.05,.055);
  float t=uTime;
  float x=p.x*7.+.9*sin(p.y*1.4-t*mix(.05,.5,uP2))*uP2*2.+.6*fbm(vec2(p.x*1.5,p.y*.4));
  float h=sin(x)*.6+sin(x*2.13+1.3)*.22+sin(x*.47+2.)*.35;
  float dh=cos(x)*.6+cos(x*2.13+1.3)*.47+cos(x*.47+2.)*.16;
  vec3 N=normalize(vec3(-dh*mix(.3,1.6,uP1),.05,1.));
  float rim=pow(1.-N.z,1.2);
  float dif=max(dot(N,normalize(vec3(-.35,.25,1.))),0.);
  float pile=.9+.2*vnoise(uv*uRes*vec2(.25,.08));
  vec3 col=base*(.2+.5*dif)*mix(.5,1.,smoothstep(-1.,1.,h))+base*2.2*rim+(base*.6+.08)*rim*rim*1.5;
  col*=pile;
  vec3 lc=mix(vec3(.8,.88,1.),vec3(1.,.78,.5),uP4);
  float pools=0.;
  for(int i=0;i<3;i++){
    float fi=float(i);
    vec2 c=vec2(sin(t*mix(.02,.15,uP5)*(1.+fi*.6)+fi*2.1)*A.x*.34,sin(t*mix(.015,.1,uP5)*(1.+fi*.4)+fi*1.3)*.15-.03);
    vec2 d=(p-c)*vec2(1.,.75);
    pools+=exp(-dot(d,d)/.05)*(.8+.2*fi);
  }
  col*=mix(1.,.25+pools*2.,uP3);
  col+=lc*pools*uP3*.06*(1.+rim*2.);
  col*=mix(lc,vec3(1.),.5)*(1.+k*.3);
  col*=smoothstep(-.7,-.1,p.y)*.6+.4;
  return lxFinish(col*1.3,uv);
}
@style {"id":"lx-pearl","label":"Pearl Shimmer","desc":"Soft mother-of-pearl iridescence that flows slowly, or a wall of glossy pearls catching the light.","events":[4,7,8,17],"weight":"medium","params":[["Look",0,{"steps":["Nacre","Pearl wall"]}],["Iridescence",0.55],["Flow",0.3],["Pearl size",0.5],["Tint",0.4],["Sparkle",0.5],["Beat shimmer",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick()*uP6;
  float t=uTime*mix(.02,.2,uP2);
  vec3 pearl=mix(vec3(.95,.9,.86),vec3(.86,.9,.97),uP4);
  vec3 col;
  if(opt(uP0,2)==0){
    vec2 q=p*1.5;vec2 w=warp(q,t*3.,1.3);
    float th=fbm(w*1.2+t*.2)*2.2+q.y*.35;
    float terr=.5+.5*sin(th*38.);
    vec3 ir=lxRainbow(th*1.2+.1+t*.2);
    float m=uP1*(.15+.55*smoothstep(.35,.75,fbm(w*2.+5.)));
    float sh=pow(.5+.5*sin(th*3.+t*2.),3.);
    col=pearl*(.5+.08*terr+.25*fbm(w*3.)+.35*sh);
    col+=(ir-.45)*.55*m*(.5+sh);
    col+=mix(pearl,ir,.3*uP1)*.4*pow(sh,4.);
    col*=.85+.15*smoothstep(-.6,.6,p.y);
  }else{
    float sc=mix(16.,5.,uP3);vec2 q=p*sc+vec2(uTime*.05,0.);
    vec2 S=vec2(1.,1.7320508);
    vec2 a=mod(q,S)-S*.5,b=mod(q-S*.5,S)-S*.5;
    vec2 g=dot(a,a)<dot(b,b)?a:b;vec2 id=floor((q-g)*2.+.5);
    float r=.48;float l=length(g);float px=sc*1.5/uRes.y;
    float body=smoothstep(r+px,r-px,l);
    vec3 n=vec3(g/r,sqrt(max(1.-l*l/(r*r),0.)));
    vec3 L=normalize(vec3(cos(uTime*.2)*.5-.3,.6,.8));
    float dif=max(dot(n,L),0.);float sp=pow(max(dot(reflect(-L,n),vec3(0.,0.,1.)),0.),40.);
    float fr=lxSq(1.-n.z);float hv=h21(id);
    vec3 ir=lxRainbow(n.x*.4+n.y*.3+hv+t);
    vec3 pc=pearl*mix(.92,1.05,hv);
    col=pc*(.18+.72*dif)+mix(pc,ir,uP1)*fr*.55+vec3(1.)*sp*.9;
    col*=body;
    col+=vec3(.04,.035,.03)*(1.-body);
  }
  vec2 gq=p*18.;vec2 gb=floor(gq);
  vec2 id=gb;float h=h21(id+31.);
  float tw=pow(max(sin(uTime*mix(.5,1.5,h21(id+1.))+h*50.),0.),20.)*step(h,.25);
  tw=max(tw,k*step(h,.06));
  col+=vec3(1.,.98,.96)*lxStar(gq-(id+.5+(h22(id)-.5)*.5),.8)*tw*uP5;
  col*=1.+k*.15;
  return lxFinish(col*1.2,uv);
}
@style {"id":"lx-rosewaves","label":"Rose Gold Waves","desc":"Layered metallic waves roll slowly across the screen, each with a bright polished edge and soft shadow.","events":[4,7,8,17],"weight":"light","params":[["Waves",2,{"ints":[3,8]}],["Flow speed",0.35],["Wave height",0.5],["Metal",1,{"steps":["Gold","Rose gold","Champagne","Silver"]}],["Shine",0.6],["Backdrop",0.4],["Beat lift",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int m=opt(uP3,4);float k=kick()*uP6;
  float n=irange(uP0,3.,8.);float t=uTime*mix(.05,.6,uP1);float px=1.5/uRes.y;
  vec3 col=lxMetal(.25,m)*(.05+.12*uv.y)*uP5*2.;
  for(int i=0;i<8;i++){
    float fi=float(i);if(fi>=n)break;
    float f=fi/(n-1.);
    float h1=h11(fi*3.1+.5),h2=h11(fi*7.7+.2);
    float base=mix(.36,-.38,f);
    float x=p.x;
    float y=base+uP2*.11*(sin(x*mix(1.4,2.8,h1)+t*mix(.7,1.3,h2)+fi*1.7)+.55*sin(x*mix(2.8,4.6,h2)-t*.8+fi*2.3));
    float d=y-p.y;
    float sh=1.-.55*exp(-max(-d,0.)/.045)*step(d,0.);
    float a=smoothstep(-px,px,d);
    float ta=.45+.3*sin(x*1.3-t*.6+fi*2.)+.25*exp(-d*5.)-d*.6;
    vec3 c=lxMetal(ta,m)*mix(.55,1.,f);
    float line=exp(-lxSq((d-.018)/.007));
    float edge=exp(-d/.012);
    c+=lxMetal(.95,m)*(line*.9+edge*.35)*uP4*(1.+k*.5);
    c*=1.-.35*smoothstep(.0,.35,d)*(1.-f*.5);
    col=mix(col*sh,c,a);
  }
  col*=1.-.2*dot(p,p);
  return lxFinish(col*1.2,uv);
}
@style {"id":"lx-diamond","label":"Diamond Facets","desc":"A turning brilliant-cut gem, or a full wall of facets, flashing white light and rainbow fire as the light moves.","events":[4,7,8,17],"weight":"medium","params":[["Layout",0,{"steps":["Gem","Facet wall"]}],["Facets",2,{"ints":[6,16]}],["Spin",0.25],["Fire",0.5],["Sparkle",0.6],["Tint",0,{"steps":["White","Champagne","Pink","Blue"]}],["Beat sparkle",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick()*uP6;int tn=opt(uP5,4);
  vec3 tint=tn==0?vec3(1.):tn==1?vec3(1.,.9,.72):tn==2?vec3(1.,.8,.88):vec3(.78,.9,1.);
  float N=irange(uP1,6.,16.);float sp=mix(.02,.4,uP2);float lt=uTime*sp;
  vec3 col=vec3(.02,.022,.03);float bright=0.,edge=0.,fid=0.;float inside=1.;
  if(opt(uP0,2)==0){
    float R=.4;float r=length(p)/R;float a=atan(p.y,p.x)+uTime*sp*.3;
    float sw=TAU/N;float am=mod(a,sw)-sw*.5;
    float rp=r*cos(am)/cos(sw*.5);
    inside=smoothstep(1.+1.5/uRes.y/R,1.-1.5/uRes.y/R,rp);
    float r0,r1,j;
    if(rp<.42){r0=0.;r1=.42;j=0.;}else if(rp<.7){r0=.42;r1=.7;j=1.;}else if(rp<.9){r0=.7;r1=.9;j=2.;}else{r0=.9;r1=1.;j=3.;}
    float nn=j==3.?N*2.:N;
    float an=a/TAU*nn+.5*mod(j,2.);
    float u=fract(an),v=(rp-r0)/(r1-r0);
    float tri=j==0.?0.:float(u>v)+2.*float(u+v>1.);
    vec3 id=vec3(j,mod(floor(an),nn),tri);
    fid=h21(id.xy*vec2(7.,1.3)+id.z*3.1);
    float fw=max(fwidth(u),1e-4),vw=max(fwidth(v),1e-4),dw1=max(fwidth(u-v),1e-4),dw2=max(fwidth(u+v),1e-4);
    float e1=min(u,1.-u)/fw,e2=min(v,1.-v)/vw;
    float e3=min(abs(u-v)/dw1,abs(u+v-1.)/dw2);if(j==0.)e3=1e3;
    edge=smoothstep(1.6,0.,min(min(e1,e2),e3))*(j==0.?step(.001,e1):1.);
    edge*=inside;
    col+=tint*.2*exp(-max(r-1.,0.)*4.)*(1.-inside)*.5;
  }else{
    vec2 q=rot(uTime*sp*.1)*p*mix(3.,9.,N/16.);
    vec2 b=floor(q);float f1=9.,f2=9.;vec2 best=b;
    for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
      vec2 id=b+vec2(i,j);vec2 c=id+h22(id);float d=length(q-c);
      if(d<f1){f2=f1;f1=d;best=id;}else if(d<f2)f2=d;
    }
    fid=h21(best);
    float ew=fwidth(f2-f1);
    edge=smoothstep(1.5*ew,0.,f2-f1);
  }
  float ang=fid*TAU;
  bright=pow(.5+.5*cos(ang*3.-lt*TAU),8.)+.35*pow(.5+.5*cos(ang*5.+lt*TAU*1.3),14.);
  vec3 fire=hsv(fract(fid*3.7+uTime*.03),.75,1.);
  vec3 fc=mix(tint,fire,uP3*.65*step(.3,fid));
  float body=.05+.12*fid;
  col=mix(col,tint*body+fc*bright*1.1,inside);
  col+=tint*edge*(.25+.6*bright);
  vec2 gq=p*12.;vec2 gb=floor(gq);
  for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
    vec2 id=gb+vec2(i,j);float h=h21(id+77.);if(h>.3)continue;
    vec2 c=id+.5+(h22(id+2.)-.5)*.6;
    float tw=pow(max(sin(uTime*mix(.8,2.,h21(id+5.))+h*60.),0.),24.);
    tw=max(tw,k*step(h,.1));
    vec2 d=gq-c;
    vec3 fc2=mix(tint,lxRainbow(length(d)*.8+h),uP3*.5);
    col+=fc2*lxStar(d,1.)*tw*uP4*inside*1.2;
  }
  return lxFinish(col*1.15,uv);
}
@style {"id":"lx-deco","label":"Art Deco Fans","desc":"An original Art Deco pattern of overlapping fan shells in metal lines and enamel, with a light glint sweeping across.","events":[4,7,8,17],"weight":"light","params":[["Fan size",0.45],["Line detail",2,{"ints":[3,9]}],["Light sweep",0.4],["Metal",0,{"steps":["Gold","Rose gold","Champagne","Silver"]}],["Enamel",0,{"steps":["Onyx","Emerald","Navy","Burgundy","Ivory"]}],["Line weight",0.45],["Beat pulse",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int m=opt(uP3,4);int en=opt(uP4,5);float k=kick()*uP6;
  vec3 ena=en==0?vec3(.015,.015,.02):en==1?vec3(.01,.12,.08):en==2?vec3(.02,.04,.14):en==3?vec3(.16,.01,.04):vec3(.85,.8,.7);
  float S=mix(9.,3.,uP0);
  vec2 q=p*S+vec2(0.,uTime*.04);
  float px=S*1.5/uRes.y;float w=mix(.012,.05,uP5);
  float y0=floor(q.y*2.)*.5;
  vec2 d=vec2(0.,-1.);float rr=2.;
  for(int kk=0;kk<3;kk++){
    float ry=y0-1.+float(kk)*.5;float ri=floor(ry*2.+.5);
    float off=mod(ri,2.);
    float cx=floor((q.x-off)*.5+.5)*2.+off;
    vec2 dd=q-vec2(cx,ry);
    if(length(dd)<=1.&&dd.y>=0.){d=dd;rr=length(dd);break;}
  }
  float nl=irange(uP1,3.,9.);
  float ang=atan(d.x,max(d.y,0.));
  float rays=abs(fract(ang/PI*nl*2.+.5)-.5)/(nl*2.)*PI*rr;
  float rf=rr*nl;float arc=abs(fract(rf)-.5)/nl;
  float lines=0.;
  lines=max(lines,lineAA((rr-1.)/S,w*.9/S));
  lines=max(lines,lineAA((rr-.93)/S,w*.35/S));
  float outer=step(.55,rr);
  lines=max(lines,lineAA(rays/S,w*.5/S)*outer*step(rr,.93));
  lines=max(lines,lineAA(arc/S,w*.4/S)*(1.-outer));
  lines=max(lines,lineAA((rr-.55)/S,w*.6/S));
  float core=fillAA((rr-.22)/S);
  float sweep=exp(-lxSq(fract((p.x*.55+p.y*.8)*.35-uTime*mix(.01,.12,uP2))-.5)*90.);
  float sh=.45+.35*sin(ang*2.+rr*3.)+.5*sweep;
  vec3 mt=lxMetal(sh,m);
  vec3 band=ena*(1.+.4*(1.-rr))*mix(.8,1.1,mod(floor(rf),2.));
  vec3 col=band*(1.-outer*.25);
  col=mix(col,lxMetal(.55+.4*sweep,m)*.85,core);
  col=mix(col,mt*(1.+k*.4),lines);
  col+=lxMetal(1.,m)*sweep*.15;
  col*=1.-.25*dot(p,p);
  return lxFinish(col*1.2,uv);
}

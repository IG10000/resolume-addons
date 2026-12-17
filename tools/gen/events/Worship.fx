@family {"family":"Worship","fid":"IEWO","name":"IM Worship","kind":"source","group":"Worship & Calm","desc":"IMMINENCE: slow, calm, low-contrast light backdrops for worship, weddings and theatre: rays, clouds, dawn, water, candles, stars. No strobes."}
@common
float woSq(float x){return x*x;}
// palettes: dark, mid, light. 0 warm gold, 1 heaven blue, 2 dawn rose, 3 soft violet, 4 pure white
void woPal(int k,out vec3 a,out vec3 b,out vec3 c){
  if(k==0){a=vec3(.06,.035,.015);b=vec3(.55,.36,.14);c=vec3(1.,.9,.68);}
  else if(k==1){a=vec3(.01,.03,.08);b=vec3(.22,.42,.7);c=vec3(.88,.95,1.);}
  else if(k==2){a=vec3(.07,.025,.05);b=vec3(.7,.36,.38);c=vec3(1.,.86,.74);}
  else if(k==3){a=vec3(.035,.02,.08);b=vec3(.4,.3,.68);c=vec3(.92,.86,1.);}
  else {a=vec3(.04,.04,.045);b=vec3(.5,.5,.52);c=vec3(1.,.99,.96);}
}
vec3 woRamp(float t,vec3 a,vec3 b,vec3 c){t=clamp(t,0.,1.);return mix(mix(a,b,smoothstep(0.,.55,t)),c,smoothstep(.45,1.,t));}
// calm finish: soft filmic curve, a touch of grain to hide banding
vec3 woFinish(vec3 c,vec2 uv){c=aces(max(c,0.)*1.05);return max(c+grainN(uv)*.012,0.);}
float woN2(vec2 p){return vnoise(p)*.65+vnoise(p*2.03+5.1)*.35;}
@style {"id":"wo-rays","label":"Heavenly Rays","desc":"Soft god-rays pour down from above through a gentle haze and drift very slowly.","events":[12,4,16],"weight":"light","params":[["Ray detail",0.5],["Drift speed",0.25],["Brightness",0.6],["Palette",0,{"steps":["Warm gold","Heaven blue","Dawn rose","Soft violet","Pure white"]}],["Haze",0.5],["Spread",0.5],["Dust motes",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;vec3 a,b,c;woPal(opt(uP3,5),a,b,c);
  float t=uTime*mix(.02,.25,uP1);
  vec2 s=vec2(.08*sin(t*.3),.85);
  vec2 d=p-s;float r=length(d);float an=atan(d.x,-d.y);
  float spread=mix(.35,1.1,uP5);
  float fan=exp(-woSq(an/spread)*2.);
  float det=mix(6.,22.,uP0);
  float n=woN2(vec2(an*det,t*.6))*.6+woN2(vec2(an*det*2.1+3.,-t*.4))*.4;
  float rays=pow(smoothstep(.25,.9,n),1.6)*fan*exp(-max(r-.25,0.)*1.1);
  vec3 col=woRamp(.12+.25*uv.y,a,b,c)*.6;
  float hz=fbm(p*1.6+vec2(t*.4,t*.1));
  col+=woRamp(.65,a,b,c)*hz*.35*uP4*smoothstep(-.6,.5,p.y);
  col+=woRamp(.95,a,b,c)*rays*mix(.4,1.6,uP2)*(.7+.5*hz*uP4);
  col+=c*exp(-r*3.)*.6*uP2;
  vec2 q=p*22.+vec2(0.,uTime*.15);vec2 id=floor(q);vec2 f=fract(q)-.5-(h22(id)-.5)*.6;
  float m=smoothstep(.12,0.,length(f))*step(h21(id+4.),.18)*(.5+.5*sin(uTime*.6+h21(id)*30.));
  col+=c*m*uP6*(rays*2.+.15);
  return woFinish(col,uv);
}
@style {"id":"wo-clouds","label":"Soft Clouds","desc":"Three layers of soft clouds drift slowly past each other, lit warmly from a hidden sun.","events":[12,4,16,19],"weight":"medium","params":[["Cloud cover",0.5],["Speed",0.2],["Palette",1,{"steps":["Warm gold","Heaven blue","Dawn rose","Soft violet","Pure white"]}],["Sun glow",0.55],["Softness",0.5],["Sun position",0.65]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;vec3 a,b,c;woPal(opt(uP2,5),a,b,c);
  float t=uTime*mix(.01,.12,uP1);
  vec2 sun=vec2(mix(-.6,.6,uP5)*A.x*.8,.32);
  vec3 col=woRamp(mix(.25,.75,uv.y),a,b,c);
  float sd=length(p-sun);
  col+=c*(exp(-sd*4.)*.8+exp(-sd*1.2)*.25)*uP3;
  for(int L=0;L<3;L++){
    float z=float(L)/2.;
    float sc=mix(.55,1.5,z);
    vec2 q=p*sc+vec2(t*mix(1.,2.2,z)+float(L)*7.3,float(L)*3.1);
    float d=fbm(q*1.2)*.75+woN2(q*3.+1.7)*.25;
    float cov=mix(.62,.36,uP0);float sft=mix(.1,.38,uP4);
    float dens=smoothstep(cov,cov+sft,d)*smoothstep(-.7,.1,p.y+z*.3);
    float lit=clamp((fbm(q*1.2-normalize(sun-p)*.08)-d)*6.+.5,0.,1.);
    vec3 cc=mix(woRamp(.45,a,b,c),woRamp(1.,a,b,c),lit*.8+.2*z);
    cc+=c*exp(-sd*2.)*uP3*.5*(1.-dens*.5);
    col=mix(col,cc,dens*mix(.55,.95,z));
  }
  return woFinish(col*.95,uv);
}
@style {"id":"wo-motes","label":"Gentle Light Particles","desc":"Soft orbs of light rise and float very slowly through a warm glow, near ones large and blurred, far ones small.","events":[12,4,16,17],"weight":"medium","params":[["Amount",0.5],["Size",0.5],["Rise speed",0.25],["Palette",0,{"steps":["Warm gold","Heaven blue","Dawn rose","Soft violet","Pure white"]}],["Background",0.5],["Glow",0.55]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;vec3 a,b,c;woPal(opt(uP3,5),a,b,c);
  vec3 col=woRamp(.18+.35*exp(-dot(p,p)*2.),a,b,c)*uP4*1.3;
  col*=.8+.3*woN2(p*1.5+uTime*.02);
  for(int L=0;L<3;L++){
    float z=float(L)/2.;
    float sc=mix(12.,4.,z)/mix(.6,1.5,uP1);
    vec2 q=p*sc+vec2(float(L)*9.1,-uTime*mix(.05,.5,uP2)*mix(.5,1.,z));
    vec2 bq=floor(q);
    for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
      vec2 id=bq+vec2(i,j);float h=h21(id+float(L)*23.);
      if(h>mix(.08,.45,uP0))continue;
      vec2 o=id+.5+(h22(id+float(L))-.5)*.6+vec2(sin(uTime*.2+h*30.),cos(uTime*.17+h*20.))*.15;
      float r=mix(.08,.3,h21(id+9.))*mix(.6,1.3,z);
      float d=length(q-o);
      float soft=mix(.15,.55,z);
      float orb=smoothstep(r,r*(1.-soft),d)*.7+exp(-d/r*2.)*.5*uP5;
      float tw=.65+.35*sin(uTime*mix(.2,.6,h)+h*40.);
      col+=woRamp(mix(.7,1.,h21(id+3.)),a,b,c)*orb*tw*mix(.4,1.,z);
    }
  }
  return woFinish(col,uv);
}
@style {"id":"wo-dawn","label":"Dawn Horizon","desc":"A sun glows on a hazy horizon above layered soft hills, with gentle streaks of cloud across a dawn sky.","events":[12,4,16],"weight":"medium","params":[["Sun height",0.35],["Palette",2,{"steps":["Warm gold","Heaven blue","Dawn rose","Soft violet","Pure white"]}],["Hills",0.6],["Haze",0.5],["Cloud streaks",0.45],["Sun glow",0.6],["Slow rise",0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;vec3 a,b,c;woPal(opt(uP1,5),a,b,c);
  float hz=-.12;
  float sh=mix(-.18,.32,uP0)+uP6*.05*sin(uTime*.02);
  vec2 sun=vec2(0.,sh);
  float y=p.y-hz;
  vec3 sky=mix(woRamp(.85,a,b,c),woRamp(.25,a,b,c)*1.2,smoothstep(0.,.7,y));
  sky=mix(sky,c,exp(-abs(y)*6.)*.35);
  float sd=length((p-sun)*vec2(1.,1.15));
  float px=1.5/uRes.y;
  sky+=c*(fillAA(sd-.06)*1.5+exp(-sd*5.)*.9*uP5+exp(-sd*1.4)*.3*uP5);
  float st=fbm(vec2(p.x*1.2+uTime*.01,y*9.))*smoothstep(.0,.15,y)*smoothstep(.6,.2,y);
  sky=mix(sky,woRamp(.6,a,b,c)+c*exp(-sd*2.)*.6,smoothstep(.5,.75,st)*uP4*.8);
  vec3 col=sky;
  for(int L=0;L<3;L++){
    float z=float(L)/2.;
    float hgt=hz-.02-z*.13+uP2*(.06+.04*(1.-z))*(fbm(vec2(p.x*mix(1.2,2.4,z)+float(L)*5.+uTime*.003*(1.+z),float(L)))-.35);
    float m=smoothstep(px,-px,p.y-hgt);
    vec3 hc=mix(woRamp(.62,a,b,c),a*.7,z*.85+.05);
    hc=mix(hc,woRamp(.75,a,b,c),exp(-(hgt-p.y)*12.)*mix(.6,.15,z)*uP3);
    col=mix(col,hc,m);
  }
  col+=c*uP3*.2*exp(-abs(p.y-hz+.03)*10.);
  return woFinish(col,uv);
}
@style {"id":"wo-water","label":"Water Ripple Calm","desc":"A calm water surface with slow ripples, soft rings and gentle light patterns dancing underneath.","events":[12,4,16,19],"weight":"medium","params":[["Ripples",0.4],["Speed",0.25],["Palette",1,{"steps":["Warm gold","Heaven blue","Dawn rose","Soft violet","Pure white"]}],["Caustic light",0.5],["Drop rings",0.4],["Sparkle",0.3]]}
float woWave(vec2 p,float t,float amp,float rings){
  float h=0.;
  h+=sin(dot(p,vec2(1.,.3))*6.+t*1.1)*.3+sin(dot(p,vec2(-.4,1.))*8.-t*1.3)*.2+sin(dot(p,vec2(.7,-.7))*11.+t*1.7)*.12;
  h+=(woN2(p*3.+t*.2)-.5)*.6;
  h*=amp;
  for(int i=0;i<3;i++){
    float fi=float(i);float per=8.;float ph=fract(t*.08+fi/3.);
    vec2 c=(vec2(h11(floor(t*.08+fi/3.)*3.1+fi),h11(floor(t*.08+fi/3.)*7.7+fi*2.))-.5)*vec2(1.4,.8);
    float r=length(p-c);float R=ph*1.2;
    h+=rings*sin((r-R)*40.)*exp(-woSq((r-R)*12.))*(1.-ph)*smoothstep(0.,.15,ph)*.25;
  }
  return h;
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;vec3 a,b,c;woPal(opt(uP2,5),a,b,c);
  float t=uTime*mix(.15,1.,uP1);float amp=mix(.3,1.4,uP0);
  float e=.004;
  float h=woWave(p,t,amp,uP4),hx=(woWave(p+vec2(e,0.),t,amp,uP4)-h)/e,hy=(woWave(p+vec2(0.,e),t,amp,uP4)-h)/e;
  vec3 N=normalize(vec3(-hx*.04,-hy*.04,1.));
  vec3 deep=woRamp(.25,a,b,c),sky=woRamp(.85,a,b,c);
  float fres=pow(1.-N.z,1.)*6.;
  vec3 col=mix(deep,sky,clamp(.25+fres+N.y*2.,0.,1.));
  vec2 cq=p*4.+N.xy*1.5;
  float ca=pow(abs(sin(cq.x*3.+woN2(cq*.8+t*.15)*6.)*sin(cq.y*3.+woN2(cq*.8-t*.12+4.)*6.)),.35);
  float caus=pow(1.-ca,3.);
  col+=c*caus*uP3*.35;
  float spk=pow(max(dot(reflect(vec3(0.,0.,-1.),N),normalize(vec3(.3,.5,.8))),0.),300.);
  col+=c*spk*uP5*3.;
  col*=1.-.25*dot(p,p);
  return woFinish(col,uv);
}
@style {"id":"wo-glass","label":"Stained Light","desc":"Abstract panes of coloured glass glow softly as light slowly moves across them. Shapes only, no symbols.","events":[12,4,16,19],"weight":"light","params":[["Pane size",0.5],["Light drift",0.25],["Colour",0.6],["Lead lines",0.5],["Glow",0.6],["Palette",0,{"steps":["Jewel","Warm","Cool","Pastel"]}]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int pk=opt(uP5,4);
  float sc=mix(9.,3.,uP0);vec2 q=p*sc;
  vec2 bq=floor(q);float f1=9.,f2=9.;vec2 best=bq;
  for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
    vec2 id=bq+vec2(i,j);vec2 o=id+.5+(h22(id)-.5)*.8;float d=length(q-o);
    if(d<f1){f2=f1;f1=d;best=id;}else if(d<f2)f2=d;
  }
  float hv=h21(best+.3);
  float ji=floor(hv*5.);
  float hh=pk==0?(ji==0.?.98:ji==1.?.61:ji==2.?.4:ji==3.?.1:.78):pk==1?fract(.0+hv*.14):pk==2?fract(.45+hv*.25):hv;
  vec3 pane=hsv(hh,mix(.15,.9,uP2)*(pk==3?.45:1.),mix(.7,1.,h21(best+5.)));
  float t=uTime*mix(.01,.1,uP1);
  vec2 lc=vec2(sin(t*1.3)*A.x*.35,cos(t)*.2+.05);
  vec2 lc2=vec2(-lc.x*.8,-.15+.1*sin(t*.7));
  float light=.06+1.15*exp(-dot(p-lc,p-lc)*5.)+.55*exp(-dot(p-lc2,p-lc2)*5.)+.12*woN2(q*.4+t);
  float tex=.85+.15*woN2(q*3.+best);
  float inner=smoothstep(.0,.35,f2-f1);
  vec3 col=pane*light*tex*mix(.5,1.,uP4)*(.55+.45*inner);
  float lead=smoothstep(.0,.04+.02*sc/6.,f2-f1-mix(0.,.05,uP3));
  col=mix(pane*.06+vec3(.015),col,lead);
  col+=pane*exp(-dot(p-lc,p-lc)*3.)*.35*uP4;
  col*=.9+.1*sin(uTime*.1+hv*20.);
  return woFinish(col*.85,uv);
}
@style {"id":"wo-candles","label":"Candle Glow Field","desc":"A field of small candle flames flickers gently, sharp in the middle distance and soft bokeh behind.","events":[12,4,16,17],"weight":"medium","params":[["Candles",0.5],["Flicker",0.4],["Warmth",0.6],["Depth blur",0.5],["Glow",0.6],["Darkness",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 fl=mix(vec3(1.,.82,.6),vec3(1.,.62,.25),uP2);
  vec3 col=fl*.07*(1.-uP5)*exp(-woSq(p.y+.3)*3.);
  for(int L=0;L<3;L++){
    float z=float(L)/2.;
    float sc=mix(14.,5.,z);
    float yb=mix(.06,-.3,z);
    vec2 q=p*sc;q.y-=yb*sc;q.x+=float(L)*5.7;
    vec2 bq=vec2(floor(q.x),0.);
    for(int i=-1;i<=1;i++){
      vec2 id=bq+vec2(float(i),float(L)*11.);float h=h21(id);
      if(h>mix(.3,.95,uP0))continue;
      float x0=id.x+.5+(h21(id+4.)-.5)*.6;float y0=(h21(id+7.)-.5)*.9;
      vec2 d=q-vec2(x0,y0);
      float fk=1.+uP1*.25*(woN2(vec2(uTime*3.+h*40.,h))-.5);
      float blur=mix(.0,.6,(1.-z)*uP3);
      vec2 fd=d-vec2(sin(uTime*2.+h*20.)*.025*uP1*(d.y-.12),.16);
      float tl=.42*fk;float tt=clamp(fd.y/tl,0.,1.);
      float fr=mix(.085,.0,pow(tt,.8));
      float fs=length(vec2(fd.x,fd.y-clamp(fd.y,0.,tl)))-fr;
      float flame=smoothstep(.015+blur*.35,-.015-blur*.15,fs);
      float core=smoothstep(.02,-.02,length((fd-vec2(0.,.06))*vec2(1.5,.8))-.045)*(1.-blur);
      float halo=exp(-length(d-vec2(0.,.3))*mix(1.9,1.1,blur))*uP4;
      float body=smoothstep(.01+blur*.2,-.01,max(abs(d.x)-.12,max(d.y-.08,-d.y-.9)));
      vec3 c=mix(fl*vec3(1.,.75,.5),fl,smoothstep(.0,-.04,fs))*flame*1.5+fl*halo*.5*fk+vec3(1.,.96,.88)*core*.9;
      c+=fl*.14*body*mix(.7,.3,blur)*(.4+.6*exp(-max(-d.y,0.)*1.5))*(1.-step(.08,d.y));
      col+=c*mix(.45,1.,z);
    }
  }
  return woFinish(col,uv);
}
@style {"id":"wo-mist","label":"Mountain Mist","desc":"Layered mountain ridges fade into soft mist that drifts slowly between them under a pale sky.","events":[12,4,16,19],"weight":"heavy","params":[["Ridges",2,{"ints":[3,6]}],["Mist",0.6],["Drift speed",0.2],["Palette",1,{"steps":["Warm gold","Heaven blue","Dawn rose","Soft violet","Pure white"]}],["Light",0.5],["Peak height",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;vec3 a,b,c;woPal(opt(uP3,5),a,b,c);
  float n=irange(uP0,3.,6.);float t=uTime*mix(.003,.04,uP2);float px=1.5/uRes.y;
  vec3 col=mix(woRamp(.9,a,b,c),woRamp(.45,a,b,c),smoothstep(-.1,.6,p.y));
  vec2 sun=vec2(-.35*A.x,.2);col+=c*exp(-length(p-sun)*3.)*.5*uP4;
  for(int i=0;i<6;i++){
    float fi=float(i);if(fi>=n)break;
    float z=fi/(n-1.);
    float x=p.x*mix(.9,2.2,z)+fi*3.7+t*mix(.3,1.,z);
    float ridge=1.-abs(2.*vnoise(vec2(x*1.4,fi))-1.);
    float hgt=mix(.15,-.35,z)+uP5*mix(.22,.12,z)*(fbm(vec2(x,fi*2.))-.4+ridge*.25);
    float m=smoothstep(px,-px,p.y-hgt);
    vec3 rc=mix(woRamp(.62,a,b,c),a*.8,z);
    float shade=.85+.25*(fbm(vec2(x*4.,p.y*6.))-.5);
    rc*=shade;
    rc=mix(rc,woRamp(.85,a,b,c),(1.-z)*.45);
    col=mix(col,rc,m);
    float mist=fbm(vec2(p.x*1.4+t*3.*(1.+z)+fi*2.,p.y*4.+fi))*exp(-max(p.y-hgt+.03,0.)*9.)*smoothstep(-.12,0.,hgt-p.y+.08);
    col=mix(col,woRamp(.9,a,b,c),clamp(mist*uP1*1.3,0.,.85));
  }
  return woFinish(col*.95,uv);
}
@style {"id":"wo-stars","label":"Starry Night Calm","desc":"A deep, quiet night sky: stars twinkle softly, a faint milky band glows and the sky turns very slowly.","events":[12,4,16,19],"weight":"medium","params":[["Stars",0.6],["Twinkle",0.4],["Milky band",0.5],["Rotation",0.2],["Sky",0,{"steps":["Night blue","Violet","Teal","Black"]}],["Horizon glow",0.4],["Shooting stars",0.2]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int sk=opt(uP4,4);
  vec3 top=sk==0?vec3(.005,.01,.04):sk==1?vec3(.015,.005,.04):sk==2?vec3(.0,.02,.03):vec3(.004);
  vec3 hor=sk==0?vec3(.08,.12,.28):sk==1?vec3(.22,.1,.3):sk==2?vec3(.04,.2,.22):vec3(.06,.06,.07);
  vec3 col=mix(hor*(.4+.6*uP5),top,smoothstep(-.6,.4,p.y));
  vec2 q=rot(uTime*mix(0.,.006,uP3))*(p-vec2(0.,-.9))+vec2(0.,.9);
  vec2 bd=rot(.5)*q;
  float band=exp(-woSq(bd.y/.22))*(.4+.8*fbm(bd*3.));
  float dust=smoothstep(.45,.7,fbm(bd*5.+3.))*exp(-woSq(bd.y/.1));
  col+=mix(hor*1.5,vec3(.7,.75,.9),.45)*band*uP2*.9*(1.-dust*.75);
  for(int L=0;L<3;L++){
    float z=float(L)/2.;
    float sc=mix(60.,20.,z);vec2 s=q*sc+float(L)*31.;
    vec2 id=floor(s);vec2 f=fract(s)-.5-(h22(id)-.5)*.7;
    float h=h21(id);float dens=mix(.08,.45,uP0)*(1.+band*uP2*1.5)*mix(1.,.5,z);
    float on=step(h,dens);
    float tw=1.-uP1*.6*(.5+.5*sin(uTime*mix(.4,1.4,h21(id+3.))+h*60.));
    float r=length(f)*sc;float pxs=sc/uRes.y;
    float rr=r/(pxs*mix(1.6,4.,z));float st=(exp(-rr*rr)+.12*exp(-rr*1.2))*mix(.8,2.4,h21(id+6.));
    vec3 sc3=mix(vec3(.75,.85,1.),vec3(1.,.9,.75),h21(id+8.));
    col+=sc3*st*on*tw*mix(.5,1.,z);
  }
  float per=9.;float ph=fract(uTime/per);float si=floor(uTime/per);
  if(h11(si*1.7)<uP6*2.){
    vec2 a0=vec2(mix(-.7,.5,h11(si*3.1))*A.x*.8,mix(.1,.45,h11(si*5.3)));
    vec2 dir=normalize(vec2(-1.,-.45));
    vec2 hd=a0+dir*ph*1.4;
    float dl=sdSeg(p,hd-dir*.25,hd);
    float along=clamp(dot(p-hd,-dir)/.25,0.,1.);
    col+=vec3(.9,.95,1.)*exp(-dl/.0025)*(1.-along)*smoothstep(0.,.1,ph)*smoothstep(.6,.3,ph)*.8;
  }
  return woFinish(col,uv);
}
@style {"id":"wo-breath","label":"Breath Pulse","desc":"A very slow two-colour glow that swells and settles like calm breathing, about six breaths a minute.","events":[12,4,16],"weight":"light","params":[["Breaths per minute",2,{"ints":[4,10]}],["Depth",0.5],["Colour A",0.52],["Colour B",0.7],["Glow",0.6],["Drift",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float bpm=irange(uP0,4.,10.);
  float br=.5-.5*cos(tmod(bpm/60.,1.)*TAU);
  br=br*br*(3.-2.*br);
  vec3 ca=hsv(uP2,.5,1.),cb=hsv(uP3,.65,.9);
  vec2 c=vec2(sin(uTime*.03)*.15,cos(uTime*.023)*.08)*uP5*2.;
  float r=length((p-c)*vec2(.8,1.));
  float R=mix(.35,.75,br*uP1+(1.-uP1)*.5);
  float g=exp(-woSq(r/R)*1.6);
  float sw=woN2(p*1.2+vec2(uTime*.02,0.))*uP5;
  vec3 col=mix(cb*.12,cb*.45,smoothstep(-.6,.6,p.y+sw*.3));
  col=col*(1.-g*uP4*.5)+ca*mix(.45,.9,br)*g*uP4;
  col+=ca*exp(-r*r*12./(R*R))*.25*uP4*(.6+.4*br);
  col*=mix(1.,.8+.3*br,uP1);
  return woFinish(col,uv);
}

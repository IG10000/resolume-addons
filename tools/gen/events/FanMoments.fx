@family {"family":"FanMoments","fid":"IEFM","name":"IM Fan Moments","kind":"effect","group":"Fan Moments","desc":"IMMINENCE: crowd-camera moments over your clip: heart rain, a heart-bulb couple frame, glow rings, a sea of phone lights, sing-along glow, hands-up pulses, a searching spotlight and smile sparkles."}
@common
// ---------------- Fan Moments helpers (fm*) ----------------
float fmEase(float x){x=clamp(x,0.,1.);return x*x*(3.-2.*x);}
// star glint: bright core and four thin rays
float fmGlint(vec2 q,float s){q=abs(q)/max(s,1e-4);return exp(-length(q)*4.)+.7*exp(-q.x*20.-q.y*1.2)+.7*exp(-q.y*20.-q.x*1.2);}
// one layer of falling hearts. returns colour (rgb) and coverage (a)
vec4 fmHeartLayer(vec2 p,float sc,float spd,float size,float dens,float soft,float seed,int palm){
  vec2 g=p*sc;g.y+=uTime*spd*sc;
  vec2 id=floor(g);vec2 f=fract(g)-.5;
  vec3 h=vec3(h22(id+seed),h11(id.x*7.1+id.y*3.3+seed));
  if(h.z>dens)return vec4(0.);
  vec2 c=(h.xy-.5)*.4;c.x+=.12*sin(uTime*(.8+h.x)+h.y*6.);
  vec2 q=rot(sin(uTime*(.6+h.y)+h.x*9.)*.35)*(f-c);
  float s=size*(.7+.6*h.y);
  vec2 hq=q/s;hq.y=-hq.y;
  float d=sdHeart(vec2(hq.x,-hq.y+.05))*s;
  float px=1.5/uRes.y*sc;
  float a=smoothstep(px+soft,-px-soft*.5,d);
  vec3 base;
  if(palm==0)base=mix(vec3(.95,.08,.25),vec3(1.,.45,.6),h.x);
  else if(palm==1)base=mix(vec3(1.,.4,.75),vec3(.6,.75,1.),h.x);
  else if(palm==2)base=h.x<.5?gold(.8):vec3(1.,.96,.94);
  else base=hsv(h.x,.6,1.);
  // glossy shading: lighter at the top, a highlight on the left lobe
  float hl=exp(-length(hq-vec2(-.25,-.12))*7.);
  vec3 col=base*(.72+.35*(.5-hq.y*.5))+vec3(1.)*hl*.55;
  return vec4(col,a);
}
@style {"id":"fm-hearts","label":"Heart Rain","desc":"Glossy hearts drift down over the picture in three depths, near ones soft and big, far ones small, swaying and turning gently.","events":[4,17,1,7,9],"weight":"medium","params":[["Amount",0.5],["Size",0.5],["Speed",0.4],["Palette",0,{"steps":["Romance","Candy","Gold and white","Rainbow"]}],["Warm tint",0.3],["Beat pulse",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb;
  int pm=opt(uP3,4);
  col=mix(col,col*vec3(1.08,.95,.97)+vec3(.04,0.,.02),uP4);
  float sz=mix(.18,.36,uP1)*(1.+.08*kick()*uP5);
  float sp=mix(.05,.3,uP2);
  float dn=mix(.15,.8,uP0);
  vec4 l;
  l=fmHeartLayer(p,14.,sp*.55,sz,dn,.0,1.,pm);col=mix(col,l.rgb*.75,l.a*.8);
  l=fmHeartLayer(p+vec2(.3,0.),8.,sp*.8,sz,dn*.8,.0,7.,pm);col=mix(col,l.rgb,l.a);
  l=fmHeartLayer(p+vec2(.11,0.),4.,sp*1.2,sz*.9,dn*.55,.03,13.,pm);col=mix(col,l.rgb*1.05,l.a*.85);
  return col;
}
@style {"id":"fm-kisscam","label":"Kiss Cam Frame","desc":"A glowing rounded frame studded with little heart bulbs that chase around it, with a big heart badge on top that beats with the music.","events":[9,1,17,4],"weight":"medium","params":[["Colour",0,{"steps":["Pink","Red","Gold","Violet"]}],["Frame inset",0.35],["Bulbs",0.5],["Chase speed",0.4],["Badge",1,"toggle"],["Beat pulse",0.5],["Warm clip",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  int ck=opt(uP0,4);
  vec3 c=ck==0?vec3(1.,.3,.62):ck==1?vec3(1.,.12,.2):ck==2?gold(.8):vec3(.7,.35,1.);
  vec3 col=src(uv).rgb;
  col=mix(col,col*vec3(1.08,.96,.98),uP6);
  float m=mix(.03,.09,uP1);vec2 b=A*.5-m;float r=.06;
  float d=sdRB(p,b,r);
  // darken outside the frame a little, soft glossy tube on it
  col*=mix(1.,.55,smoothstep(-.002,.02,d));
  float tube=exp(-pow(d/.006,2.));
  col=mix(col,c*1.1,tube*.9)+vec3(1.)*exp(-pow((d+.002)/.0022,2.))*.35+c*exp(-abs(d)/.03)*.25;
  // heart bulbs along the outline
  float N=floor(mix(24.,72.,uP2));
  float s=perim(p,b,r);float k=floor(s*N+.5);
  vec2 bc=perimPoint(k/N,b,r);
  float bs=mix(.03,.017,uP2);
  vec2 q=(p-bc)/bs;
  float hd=sdHeart(vec2(q.x,q.y+.05))*bs;
  float ch=mod(k-floor(uTime*mix(2.,14.,uP3)),3.);
  float on=ch<.5?1.:.35;
  float bulb=smoothstep(px,-px,hd)*(uP4>.5?smoothstep(.1,.13,length(bc-vec2(0.,b.y))):1.);
  col=mix(col,mix(c,vec3(1.,.95,.97),.55*on)*on,bulb);
  col+=c*exp(-max(hd,0.)/.012)*on*.5*(uP4>.5?smoothstep(.1,.13,length(bc-vec2(0.,b.y))):1.);
  // badge on top: a heart that beats twice per beat like a heartbeat
  if(uP4>.5){
    float bt=uBeat;float hb=exp(-bt*9.)+.6*exp(-max(bt-.18,0.)*9.)*step(.18,bt);
    float bsz=.1*(1.+.12*hb*uP5);
    vec2 bp=vec2(0.,b.y-.005);
    vec2 hq=(p-bp)/bsz;
    float dd=sdHeart(vec2(hq.x,hq.y+.1))*bsz;
    float hl=exp(-length(hq-vec2(-.25,.2))*6.);
    col=mix(col*(1.-.6*exp(-max(dd,0.)/.02)),c*(.8+.3*hq.y)+vec3(1.)*hl*.6,smoothstep(px,-px,dd));
    col+=c*exp(-max(dd,0.)/(.02+.02*hb*uP5))*.6;
  }
  return col;
}
@style {"id":"fm-ring","label":"Crowd Glow Ring","desc":"A big halo of light circles the middle of the shot: a smooth glowing ring, orbiting light points and soft rays, pulsing outward on the beat.","events":[1,9,17,7],"weight":"medium","params":[["Colour",0.55],["Second colour",0.85],["Ring size",0.55],["Points",0.6],["Rays",0.5],["Beat pulse",0.5],["Focus dim",0.35]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb;
  float k=kick()*uP5;
  float R=mix(.2,.45,uP2)*(1.+.06*k);
  float r=length(p);float a=atan(p.y,p.x);
  vec3 c1=hsv(uP0,.65,1.),c2=hsv(uP1,.65,1.);
  vec3 rc=mix(c1,c2,.5+.5*sin(a+uTime*.6));
  col*=mix(1.,1.-uP6*.6,smoothstep(R*.9,R*1.4,r));
  float dr=r-R;
  float ring=exp(-abs(dr)/.004)*.8+exp(-abs(dr)/.03)*.35+exp(-abs(dr)/.1)*.15;
  // second, thinner ring a little outside, rotating dashes
  float dash=smoothstep(.2,.0,abs(fract(a/TAU*48.+uTime*.15)-.5)-.25);
  float ring2=exp(-abs(r-R*1.08)/.0025)*dash*.6;
  // orbiting points
  float pts=0.;
  float an=a/TAU*36.+uTime*.25;float ki=floor(an);float fa=fract(an)-.5;
  float hk=h11(ki+3.);
  float pr=R*(1.+(hk-.5)*.12);
  vec2 lp=vec2(fa*TAU/36.*pr,r-pr);
  pts=exp(-length(lp)/(.004+.006*hk))*step(.35,hk)*(.6+.4*sin(uTime*3.+hk*20.))*uP3;
  // rays outward
  float rays=pow(max(sin(a*18.+uTime*.3),0.),6.)*smoothstep(R,R*1.15,r)*exp(-(r-R)*3.5)*uP4;
  col+=rc*(ring*(1.+.8*k)+ring2+rays*.5)+mix(rc,vec3(1.),.6)*pts*2.;
  // soft wave out from the ring on each beat
  col+=rc*exp(-abs(r-R-uBeat*.4)/.02)*k*.4;
  return col;
}
@style {"id":"fm-phones","label":"Phone Light Sea","desc":"The bottom of the picture fills with a sea of phone torches and lighters held up by the crowd, swaying slowly, near ones big soft bokeh, far ones tiny points.","events":[1,4,17,2,12],"weight":"medium","params":[["Amount",0.6],["Height",0.3],["Sway",0.5],["Warmth",0.2],["Bokeh",0.5],["Twinkle",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb;
  float top=-.5+mix(.15,.8,uP1);
  vec3 lc=vec3(0.);
  vec3 cold=vec3(.85,.92,1.),warm=vec3(1.,.72,.38);
  for(int l=0;l<4;l++){
    float fl=float(l);
    float sc=fl<.5?42.:fl<1.5?26.:fl<2.5?15.:8.5;
    float yl=top-fl*.05;
    vec2 q=p;q.x+=sin(uTime*.45+fl*1.7+floor(q.x*sc)*.3)*.015*uP2*(1.+fl*.8);
    vec2 g=q*sc;vec2 id=floor(g);vec2 f=fract(g)-.5;
    vec2 h=h22(id+fl*31.);
    float cy=(id.y+.5)/sc;
    float present=step(h.x,mix(.12,.5,uP0)*(fl<.5?.8:1.))*smoothstep(yl,yl-.1,cy);
    vec2 jp=(h-.5)*.3;
    float d=length((f-jp)*vec2(1.,.85));
    float tw=1.-uP5*.5*(.5+.5*sin(uTime*(1.+h.y*3.)+h.x*40.));
    vec3 pc=mix(cold,warm,clamp(uP3+(h.y-.5)*.35,0.,1.));
    float b;
    if(fl<2.5){// sharp-ish points with a halo: a phone torch seen from far
      float core=smoothstep(.09,.05,d);float halo=exp(-d*mix(9.,6.,fl/2.))*.35*smoothstep(.5,.3,d);
      b=(core+halo)*mix(.55,1.,fl/2.);}
    else{// near: soft bokeh disc with a brighter rim
      float rad=mix(.18,.3,uP4)*(.85+.3*h.y);
      b=smoothstep(rad,rad-.05,d)*mix(.35,.6,smoothstep(rad*.5,rad,d))*.9;}
    lc+=pc*b*present*tw;
  }
  // glow and haze over the crowd
  float haze=smoothstep(top+.15,top-.3,p.y)*(.5+.5*fbm(p*3.+uTime*.05));
  col+=mix(cold,warm,uP3)*haze*.12*uP0;
  col+=lc;
  return col;
}
@style {"id":"fm-singalong","label":"Sing-Along Glow","desc":"A gentle, warm moment: highlights bloom softly, the colours warm up, slow motes of light float upward and the whole picture breathes very slowly.","events":[1,12,4,17,2],"weight":"light","params":[["Warmth",0.6],["Bloom",0.6],["Motes",0.6],["Breathe",0.3],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 o=src(uv).rgb;
  vec3 b1=textureLod(uSrc,uv,3.).rgb,b2=textureLod(uSrc,uv,5.).rgb;
  float br=.5+.5*sin(uTime*mix(.2,.9,uP3));
  vec3 bloom=max(b1-.2,0.)*1.1+max(b2-.12,0.)*1.4+b2*.15;
  vec3 col=o;
  vec3 warm=vec3(1.08,.98,.85);
  col=mix(col,col*vec3(1.15,1.,.8)+vec3(.04,.02,0.),uP0);
  col=screenB(col,bloom*vec3(1.,.85,.6)*uP1*(.7+.3*br));
  // slow motes
  float m=0.;
  for(int l=0;l<2;l++){float fl=float(l);vec2 g=p*(6.+fl*5.)+vec2(fl*3.1,-uTime*(.05+fl*.03));vec2 id=floor(g),f=fract(g)-.5;
    vec2 h=h22(id+fl*9.);vec2 jp=(h-.5)*.6+vec2(sin(uTime*.3+h.x*6.)*.15,0.);
    m+=(smoothstep(.1,.0,length(f-jp))+exp(-length(f-jp)*9.)*.4)*step(.55,h.y)*(.5+.5*sin(uTime*.8+h.x*30.))*(1.-fl*.35);}
  col+=vec3(1.,.8,.5)*m*uP2*.6;
  col+=vec3(1.,.7,.4)*exp(-length(p-vec2(0.,.55))*2.)*.12*uP0*(.6+.4*br);
  // very slow breathing lift of the light, vignette relaxes with it
  float v=1.-dot(p,p)*.5*(1.-br*.3);
  col*=mix(1.,v,.5);
  return mix(o,col,uP4);
}
@style {"id":"fm-handsup","label":"Hands Up Pulse","desc":"On every beat a wave of light rises from the bottom of the picture: glowing pillars, climbing chevrons and a warm floor glow that tell the crowd to lift up.","events":[1,2,3,9,17],"weight":"light","params":[["Colour",0.08],["Energy",0.6],["Chevrons",1,"toggle"],["Pillars",0.5],["Beats per pulse",0,{"steps":["1","2","4"]}],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb;
  float per=opt(uP4,3)==0?1.:opt(uP4,3)==1?2.:4.;
  float env=flashEnv(per,5.,uP5>.5?1.:0.);
  float ph=1.-env;
  vec3 c=hsv(uP0,.7,1.);
  float y=uv.y;
  // floor glow
  col+=c*exp(-y*6.)*(.25+.6*env)*uP1;
  // pillars of light rising from the floor, brightest where the wave is
  float wave=ph*1.3;
  float cols=14.;float cx=fract(uv.x*cols)-.5;float ci=floor(uv.x*cols);float hc=h11(ci+.5);
  float pil=exp(-abs(cx)/(.05+.06*hc))*smoothstep(wave+.1,wave-.25,y)*smoothstep(0.,.1,y)*exp(-y*1.5);
  col+=mix(c,vec3(1.),.3)*pil*uP3*env*.8;
  // chevrons climbing on both sides
  if(uP2>.5){
    float side=abs(p.x)-A.x*.38;
    vec2 q=vec2(side,p.y+.5-fract(uTime*.4+uBeats*.05)*.25);
    float cy=fract(q.y/.14)*.14-.07;float ciy=floor(q.y/.14);
    float d=abs(cy+abs(side)*.6)-.006;
    float shape=smoothstep(.003,-.003,d)*step(abs(side),.07);
    float lit=exp(-abs(uv.y-ph*1.15)*7.)*env;
    col+=c*shape*(.35+.9*lit)*uP1;
  }
  return col;
}
@style {"id":"fm-search","label":"Spotlight Search","desc":"The crowd shot drops into darkness while spotlights hunt across it, then lock together on the centre at every phrase with a ring and a burst of light.","events":[9,1,17,7],"weight":"medium","params":[["Darkness",0.65],["Spot size",0.55],["Spots",1,{"ints":[1,3]}],["Search speed",0.4],["Lock on phrase",1,"toggle"],["Warmth",0.35]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 clip=src(uv).rgb;
  float n=irange(uP2,1.,3.);
  float ph16=bphase(16.);
  float lockA=uP4>.5?fmEase((ph16-.75)/.12):0.;
  float R=mix(.07,.17,uP1);
  vec3 lc=mix(vec3(.85,.92,1.),vec3(1.,.85,.62),uP5);
  float light=0.;float beam=0.;
  for(int i=0;i<3;i++){if(float(i)>=n)break;
    float fi=float(i);float t=uTime*mix(.2,.9,uP3)+fi*2.1;
    vec2 sp=vec2(sin(t*1.1+fi)*.6*A.x*.5+sin(t*2.3)*.12,sin(t*.9+fi*2.)*.25+cos(t*1.7)*.06-.05);
    sp=mix(sp,vec2(0.,.02),lockA);
    float d=length((p-sp)*vec2(1.,1.15));
    float rr=R*(1.+.25*lockA);
    light=max(light,smoothstep(rr,rr*.7,d)+exp(-d/(rr*1.3))*.2);
    // the beam: a cone from a lamp above the picture down to the pool
    vec2 lamp=vec2(sp.x*.4+(fi-1.)*.3,.62);
    vec2 ab=sp-lamp;float tt=clamp(dot(p-lamp,ab)/dot(ab,ab),0.,1.);
    float w=mix(.01,rr,tt);float bd=length(p-lamp-ab*tt);
    beam+=smoothstep(w,w*.3,bd)*tt*.18*smoothstep(1.,.85,tt);
  }
  float dust=fbm(p*6.+vec2(uTime*.1,-uTime*.05));
  vec3 col=clip*mix(1.-uP0*.9,1.25,light)+lc*(light*(.12+.12*dust)+beam*(.6+.8*dust));
  // lock ring and a soft burst when the spots meet
  if(uP4>.5){float d=length((p-vec2(0.,.02))*vec2(1.,1.15));float rr=R*1.25;
    float rg=exp(-abs(d-rr-.01)/.003)*lockA+exp(-abs(d-rr-.01-(ph16-.87)*.8)/.01)*step(.87,ph16)*(1.-ph16)*6.;
    float tick=step(.94,fract(atan(p.y,p.x)/TAU*24.))*smoothstep(rr+.03,rr+.015,d)*smoothstep(rr+.005,rr+.015,d)*lockA;
    col+=lc*(rg*.8+tick*.8);}
  return col;
}
@style {"id":"fm-smile","label":"Big Smile Sparkle","desc":"Star glints twinkle on the brightest spots of the picture, with floating glitter and a soft warm glow, so a happy face on the big screen sparkles.","events":[4,17,1,9,7],"weight":"medium","params":[["Sparkle",0.6],["Size",0.5],["Colour",0,{"steps":["White","Gold","Pink","Ice"]}],["Glow",0.4],["Twinkle speed",0.5],["Glitter",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 o=src(uv).rgb;
  int ck=opt(uP2,4);
  vec3 c=ck==0?vec3(1.):ck==1?vec3(1.,.85,.5):ck==2?vec3(1.,.7,.85):vec3(.75,.9,1.);
  vec3 b=textureLod(uSrc,uv,4.).rgb;
  vec3 col=screenB(o,(max(b-.15,0.)*1.3+b*.1)*vec3(1.,.9,.75)*uP3)*mix(vec3(1.),vec3(1.05,1.,.95),uP3);
  float gl=0.;
  // glints: one per cell, placed on the cell's brightest-looking spot, living a short while
  for(int l=0;l<2;l++){
    float fl=float(l);float sc=mix(7.,13.,fl);
    vec2 g=p*sc+fl*.37;
    for(int j=0;j<4;j++){
      vec2 cid=floor(g-.5)+vec2(float(j&1),float(j>>1));
      vec2 h=h22(cid+fl*17.);
      float tt=uTime*mix(.3,1.2,uP4)+h.x*7.;float life=fract(tt);float gen=floor(tt);
      vec2 jp=h22(cid+gen*1.7)*.8+.1;
      vec2 sp=(cid+jp)/sc-fl*.37/sc;
      vec2 suv=sp/A+.5;
      float lum=luma(textureLod(uSrc,suv,3.).rgb);
      float on=mix(.2,1.,smoothstep(.1,.5,lum))*step(h.y,mix(.25,.95,uP0))*smoothstep(.95,.3,length(sp*vec2(.6,1.)));
      float s=mix(.015,.05,uP1)*(.6+.8*h.y)*sin(life*PI);
      vec2 q=rot(.3+h.x)*(p-sp);
      gl+=fmGlint(q,s)*on*sin(life*PI);
    }
  }
  // floating glitter
  float gt=0.;
  vec2 g2=p*40.+vec2(0.,uTime*.4);vec2 i2=floor(g2);vec2 f2=fract(g2)-.5;vec2 h2=h22(i2);
  gt=(smoothstep(.1,0.,length(f2-(h2-.5)*.6))+exp(-length(f2-(h2-.5)*.6)*8.)*.4)*step(.9,h2.x)*pow(.5+.5*sin(uTime*6.*mix(.5,1.5,uP4)+h2.y*40.),4.)*smoothstep(.7,.2,length(p*vec2(.7,1.)));
  col+=c*(gl*1.6*uP0+gt*uP5*1.4);
  return col;
}

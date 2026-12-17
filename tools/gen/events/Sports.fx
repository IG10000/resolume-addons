@family {"family":"Sports","fid":"IESP","name":"IM Sports","kind":"effect","group":"Sports & Halftime","desc":"IMMINENCE: stadium, arena and halftime looks over the live clip: score frames, speed lines, floodlights, team colours, replay look, goal bursts, tactic lines, victory gold, crowd waves and a ticker band."}
@common
// team colour from a hue and a shade (0 dark, 0.5 full colour, 1 near white)
vec3 spTeam(float h,float sh){vec3 c=hsv(h,.85,1.);return sh<.5?c*mix(.12,1.,sh*2.):mix(c,vec3(1.),(sh-.5)*1.7);}
float spSince(int k){
  if(k==0)return sinceLaunch();
  float per=k==1?16.:4.;
  return fract(uBeats/per)*per*secPerBeat();
}
@style {"id":"sp-score","label":"Score Flash Frame","desc":"A broadcast-style frame in your team colour with a gold inner line and a light that races round the edge and flashes on the bar.","events":[9,10,11,13],"weight":"light","params":[["Colour",0.6],["Accent",0,{"steps":["Gold","White","Silver"]}],["Thickness",0.4],["Every",0,{"steps":["Every bar","Every 2 bars","Every 4 bars"]}],["Flash",0.6],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb;
  float T=mix(.025,.075,uP2);
  vec2 b=A*.5-T;
  float d=sdBox(p,b);                 // > 0 in the frame band
  float px=1.5/uRes.y;
  float band=smoothstep(-px,px,d);
  vec3 tc=hsv(uP0,.85,.85);
  int ak=opt(uP1,3);
  vec3 ac=ak==0?gold(.85):ak==1?vec3(1.):vec3(.78,.82,.88);
  float per=4.*exp2(float(opt(uP3,3)));
  bool safe=uP5>.5;
  float fl=flashEnv(per,6.,safe?1.:0.)*uP4;
  // the band: team colour with a glossy top-light and fine stripes that flow one way
  float g=clamp(d/T,0.,1.);
  float stripes=smoothstep(.45,.55,fract((p.x+p.y)*30.-uTime*.6))*.12;
  vec3 bc=tc*(.55+.6*g)+vec3(1.)*pow(max(1.-abs(g-.35)*2.,0.),8.)*.12+tc*stripes;
  bc*=1.+fl*.8;
  col=mix(col,bc,band);
  // accent lines on both edges of the band
  float il=exp(-abs(d)/.0018)+exp(-abs(d)/.008)*.25;
  float ol=exp(-abs(d-T+.006)/.0015)*.6;
  col+=ac*(il+ol)*(1.+fl);
  // a light running round the frame
  float s=perim(p,b+T*.5,.001);
  float ph=fract(uBeats/per);
  float dt=abs(fract(s-ph+.5)-.5);
  float run=exp(-dt*60.)*exp(-abs(d-T*.5)/(T*.6));
  col+=mix(ac,vec3(1.),.5)*run*1.4;
  // the flash spills a little light onto the picture inside
  col+=tc*exp(-max(-d,0.)/.08)*(1.-band)*fl*.35;
  return col;
}
@style {"id":"sp-speed","label":"Speed Lines","desc":"Streaks of motion rush out from the centre or sideways across the picture for fast-break moments, surging on the beat.","events":[9,10,3,1],"weight":"light","params":[["Mode",0,{"steps":["Radial burst","Sideways rush"]}],["Density",0.45],["Amount",0.5],["Colour",0,{"steps":["White","Gold","Team colour"]}],["Team colour",0.6],["Beat surge",0.5],["Clear centre",0.65]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  bool rad=opt(uP0,2)==0;
  float k=kick()*uP5;
  float amt=uP2*(1.+k*.6);
  // the picture stretches along the motion
  vec3 col=vec3(0.);
  for(int i=0;i<5;i++){
    float f=float(i)/4.;
    vec2 q=rad?p*(1.-f*.05*amt):p-vec2(f*.03*amt,0.);
    col+=src(q/A+.5).rgb;
  }
  col/=5.;
  int ck=opt(uP3,3);
  vec3 lc=ck==0?vec3(1.):ck==1?gold(.85):hsv(uP4,.7,1.);
  float lines=0.;
  if(rad){
    float a=atan(p.y,p.x);float r=length(p);
    float n=floor(mix(60.,200.,uP1));
    float ca=a/TAU*n;float id=floor(ca);float fa=fract(ca)-.5;
    float hs=h11(id*1.7);
    float on=step(hs,mix(.3,.8,uP1));
    float w=mix(.05,.22,h11(id+3.))*(1.+k);
    float aa=n/(TAU*max(r,.01)*uRes.y)*1.5;
    float thin=smoothstep(w+aa,w-aa,abs(fa))*smoothstep(0.,.02,r);
    float dash=smoothstep(.0,.3,fract(r*1.5-uTime*mix(1.5,3.,hs)*(1.+k)+hs*7.))*smoothstep(1.,.6,fract(r*1.5-uTime*mix(1.5,3.,hs)*(1.+k)+hs*7.));
    float clr=smoothstep(mix(.0,.35,uP6),mix(.1,.55,uP6),r);
    lines=thin*on*dash*clr;
  }else{
    float n=floor(mix(30.,110.,uP1));
    float cy=uv.y*n;float id=floor(cy);float fy=fract(cy)-.5;
    float hs=h11(id*2.3);
    float on=step(hs,mix(.3,.8,uP1));
    float w=mix(.04,.16,h11(id+1.))*(1.+k);
    float aa=n/uRes.y*1.5;
    float thin=smoothstep(w+aa,w-aa,abs(fy));
    float x=fract(uv.x*mix(.6,1.4,hs)+uTime*mix(1.2,2.5,hs)*(1.+k)+hs*5.);
    float dash=smoothstep(0.,.4,x)*smoothstep(1.,.75,x);
    float clr=smoothstep(mix(0.,.25,uP6),mix(.05,.45,uP6),abs(uv.y-.5));
    lines=thin*on*dash*clr;
  }
  return col+lc*lines*amt*1.2;
}
@style {"id":"sp-stadium","label":"Stadium Lights Glow","desc":"Banks of floodlights blaze along the top with starburst glare, throwing hazy beams of light down across the picture.","events":[9,13,1,2,10],"weight":"medium","params":[["Light banks",2,{"ints":[2,8]}],["Glare",0.6],["Haze",0.5],["Warmth",0.25],["Beam angle",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb;
  float n=irange(uP0,2.,8.);
  vec3 lc=mix(vec3(.85,.92,1.),vec3(1.,.85,.6),uP3);
  float yb=.385;
  vec3 add=vec3(0.);
  float haze=0.;
  for(int i=0;i<8;i++){
    float fi=float(i);if(fi>=n)break;
    float bx=(fi+.5)/n*A.x*.9-A.x*.45;
    vec2 c=vec2(bx,yb);
    vec2 d=p-c;
    // the lamp panel: a grid of small bulbs
    vec2 pb=d/vec2(.085,.035);
    float panel=sdRB(d,vec2(.045,.018),.004);
    vec2 gq=d/vec2(.011,.011);vec2 gf=fract(gq)-.5;
    float bulb=smoothstep(.36,.18,length(gf))*step(panel,0.);
    add+=vec3(.05)*smoothstep(.002,-.002,panel)+lc*bulb*1.4;
    // glare: a soft core and a four-point star with a long horizontal flare
    float r=length(d);
    float core=exp(-r/.03)*1.1+exp(-r/.11)*.35;
    float star=exp(-abs(d.y)/.002)*exp(-abs(d.x)/.12)*.8+exp(-abs(d.x)/.002)*exp(-abs(d.y)/.12)*.6;
    vec2 dd=rot(.785)*d;
    star+=(exp(-abs(dd.y)/.0018)*exp(-abs(dd.x)/.08)+exp(-abs(dd.x)/.0018)*exp(-abs(dd.y)/.08))*.35;
    add+=lc*(core+star)*uP1;
    // the beam falling from the bank
    vec2 bd=normalize(vec2(-bx*mix(.1,.6,uP4),-1.));
    float along=dot(d,bd);
    float across=abs(d.x*bd.y-d.y*bd.x);
    float wdt=.03+max(along,0.)*mix(.12,.35,uP4);
    float beam=step(0.,along)*exp(-pow(abs(across/wdt),2.))*exp(-along*.9);
    float nz=.6+.4*fbm(vec2(across*8.,along*3.-uTime*.15)+fi*3.);
    haze+=beam*nz;
  }
  col+=lc*haze*uP2*.6;
  col=col*(1.-uP2*.1)+lc*uP2*.03*smoothstep(-.5,.5,p.y);
  col+=add;
  return col;
}
@style {"id":"sp-team","label":"Team Colour Wash","desc":"Washes the picture in two team colours: a duotone, a split down a glowing diagonal, or slow sweeping bands.","events":[9,10,13,1],"weight":"light","params":[["Colour 1",0.62],["Colour 1 shade",0.5],["Colour 2",0.12],["Colour 2 shade",0.6],["Look",0,{"steps":["Duotone","Split diagonal","Sweeping bands"]}],["Mix",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 c=src(uv).rgb;float l=luma(c);
  vec3 c1=spTeam(uP0,uP1),c2=spTeam(uP2,uP3);
  int lk=opt(uP4,3);
  vec3 o;
  if(lk==0){
    vec3 base=mix(c1,c2,smoothstep(.12,.8,l));
    o=base*(.12+1.15*l)+pow(l,3.)*.35;
  }else{
    float s;
    if(lk==1)s=(p.x*.8-p.y*.6)+sin(uTime*.4)*.05+(fbm(vec2(p.y*2.,uTime*.1))-.5)*.08;
    else s=sin((p.x+p.y*.5)*3.2-tmod(.6,TAU))*.5;
    float m=smoothstep(-.06,.06,s);
    vec3 tc=mix(c1,c2,m);
    o=tc*(.2+1.25*l)+pow(l,2.5)*.3;
    if(lk==1)o+=mix(c1,c2,.5)*.9*exp(-abs(s)/.006)+vec3(1.)*exp(-abs(s)/.0015)*.4;
  }
  return mix(c,o,uP5);
}
@style {"id":"sp-replay","label":"Replay Look","desc":"Turns the clip into an action replay: cooler grade, a slow-motion ghost, broadcast corner marks, a replay badge and a running timeline.","events":[9,10,11],"weight":"medium","params":[["Grade",0.6],["Ghosting",0.4],["Badge",0,{"steps":["On","Off"]}],["Badge corner",0,{"steps":["Top left","Top right"]}],["Colour",0.58],["Frame marks",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 c=src(uv).rgb;
  vec3 gh=hist(uv,5.)*.5+hist(uv,10.)*.5;
  c=mix(c,max(c,gh*.9),uP1);
  c=mix(c,(c-.5)*1.08+.5,uP0);
  c=mix(c,mix(vec3(luma(c)),c,.7)*vec3(.92,.98,1.08),uP0);
  c*=1.-uP0*.35*smoothstep(.4,1.,length(p/A*1.6));
  vec3 ac=hsv(uP4,.65,1.);
  // corner marks and a timeline along the bottom
  vec2 b=A*.5-vec2(.06,.06);vec2 q=abs(p);
  float L=.06;
  float br=(lineAA(q.x-b.x,.0016)*step(b.y-L,q.y)*step(q.y,b.y)+lineAA(q.y-b.y,.0016)*step(b.x-L,q.x)*step(q.x,b.x));
  c+=vec3(1.)*br*uP5*.9;
  float ty=-.5+.075;
  float tx0=-A.x*.5+.25,tx1=A.x*.5-.25;
  float ph=bphase(16.);
  float onLine=step(tx0,p.x)*step(p.x,tx1);
  float tl=lineAA(p.y-ty,.0012)*onLine;
  float done=step(p.x,mix(tx0,tx1,ph))*onLine;
  c+=mix(vec3(.6),ac,done)*tl*uP5*1.2;
  float head=fillAA(length(p-vec2(mix(tx0,tx1,ph),ty))-.006);
  c=mix(c,vec3(1.),head*uP5);
  if(opt(uP2,2)==0){
    float sx=opt(uP3,2)==0?-1.:1.;
    vec2 bc=vec2(sx*(A.x*.5-.2),.5-.13);
    vec2 d=p-bc;
    float box=sdRB(d,vec2(.12,.045),.012);
    float sh=exp(-max(box,0.)/.012)*.5*(1.-fillAA(box));
    c*=1.-sh;
    vec3 bxc=mix(ac*.55,ac,smoothstep(-.045,.045,d.y));
    float sheen=exp(-pow(abs((d.x+d.y*.6-mix(-.3,.3,bphase(4.)))/.03),2.))*.25;
    c=mix(c,bxc+sheen,fillAA(box));
    // a circular arrow with a play triangle inside: the replay mark
    vec2 ic=d-vec2(-.075,0.);
    float rr=length(ic);float an=atan(ic.y,ic.x);
    float gap=step(-2.3,an)*step(an,-.9);
    float arcM=fillAA(abs(rr-.024)-.0045)*(1.-gap);
    vec2 ah=ic-.024*vec2(cos(-.9),sin(-.9));
    float tri=sdStar(rot(.3)*ah,.011,3.,3.);
    float play=sdStar(rot(1.5708)*(ic-vec2(.002,0.)),.010,3.,3.);
    float icon=max(max(arcM,fillAA(tri)),fillAA(play));
    // three bars to the right: a speed / slow-motion mark
    float bars=0.;
    for(int i=0;i<3;i++){vec2 bq=d-vec2(-.015+float(i)*.034,0.);bars=max(bars,fillAA(sdRB(bq,vec2(.011,.012+.005*float(i)),.003)));}
    c=mix(c,vec3(1.),max(icon,bars*.9));
  }
  return c;
}
@style {"id":"sp-goal","label":"Goal Burst","desc":"A celebration explosion: a hot flash, a shockwave ring, light spokes and a fountain of sparks that arc and fall, on launch or on the bar.","events":[9,10,17,18,1],"weight":"medium","params":[["Fire",1,{"steps":["On launch","Every 4 bars","Every bar"]}],["Size",0.6],["Colours",0,{"steps":["Gold","Team colour","White"]}],["Team colour",0.6],["Sparks",0.7],["Flash",0.4],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb;
  int fk=opt(uP0,3);
  float t=spSince(fk);
  float fn=fk==0?0.:bindex(fk==1?16.:4.);
  bool safe=uP6>.5;
  if(fk==2&&safe&&4.*secPerBeat()<.34)t=fract(uBeats/8.)*8.*secPerBeat();
  float sz=mix(.6,1.4,uP1);
  int ck=opt(uP2,3);
  vec3 c1=ck==0?gold(.72):ck==1?hsv(uP3,.75,1.):vec3(1.);
  vec3 c2=ck==0?vec3(1.,.95,.8):ck==1?mix(hsv(uP3,.4,1.),vec3(1.),.5):vec3(.8,.9,1.);
  float life=exp(-t*1.4);
  float r=length(p);float a=atan(p.y,p.x);
  // flash, kept to the centre and short
  float fl=exp(-t*9.)*uP5*(safe?.75:1.);
  col=col*(1.+fl*.8)+c2*exp(-r/(.25*sz))*fl;
  // shockwave ring
  float R=(1.-exp(-t*3.))*sz*.75;
  float ring=exp(-pow(abs((r-R)/(.006+.03*t)),2.))*exp(-t*2.2);
  col+=c2*ring*1.2;
  // light spokes
  float sp=pow(vnoise(vec2(a*12.,fn*5.)),4.)*3.;
  float spoke=sp*smoothstep(R*1.1+.02,0.,r)*exp(-t*2.5)*smoothstep(0.,.05,r);
  col+=c1*spoke*.6;
  // sparks: ballistic streaks
  vec3 sk=vec3(0.);
  for(int i=0;i<24;i++){
    float fi=float(i);
    vec2 hh=h22(vec2(fi,fn*3.1+1.));
    float ang=hh.x*TAU;float v=mix(.35,1.1,hh.y)*sz;
    vec2 dir=vec2(cos(ang),sin(ang)*.85+.25);
    float tt=max(t-.02,0.);
    float drag=(1.-exp(-tt*2.))/2.;
    vec2 pos=dir*v*drag-vec2(0.,.35*tt*tt);
    vec2 prev=dir*v*((1.-exp(-max(tt-.06,0.)*2.))/2.)-vec2(0.,.35*max(tt-.06,0.)*max(tt-.06,0.));
    float d=sdSeg(p,prev,pos);
    float fade=exp(-tt*mix(1.,2.2,h11(fi)));
    sk+=mix(c1,c2,h11(fi+.5))*(smoothstep(.006,.0015,d)*1.6+exp(-d/.014)*.4)*fade;
  }
  col+=sk*uP4*step(.0,t);
  col+=c1*exp(-r/(.1*sz))*exp(-t*3.)*.5;
  return col;
}
@style {"id":"sp-field","label":"Field Lines Overlay","desc":"Glowing pitch, court or track markings laid over the clip in perspective, with tactic arrows that draw themselves on.","events":[9,10,11,14],"weight":"medium","params":[["Sport",0,{"steps":["Football pitch","Basketball court","Running track"]}],["Line glow",0.6],["Perspective",0.5],["Colour",0.35],["Tint",0.0],["Tactic arrows",0.6]]}
float spLine(float d,float w){float aa=fwidth(d)*1.2+1e-5;return smoothstep(w+aa,w-aa,abs(d));}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb;
  float k=mix(0.,1.8,uP2);
  float w=1.+k*(p.y+.5);
  vec2 f=vec2(p.x*w,(p.y+.5)*w*mix(1.,1.6,uP2)-.5*mix(1.,1.9,uP2));
  f*=.9;
  int sk=opt(uP0,3);
  float d=1e3;
  float lw=.004;
  if(sk==0){
    vec2 h=vec2(.82,.5);
    d=abs(sdBox(f,h));
    d=min(d,max(abs(f.x),abs(f.y)-h.y));
    d=min(d,abs(length(f)-.13));
    vec2 q=vec2(abs(f.x),f.y);
    d=min(d,abs(sdBox(q-vec2(h.x-.13,0.),vec2(.13,.28))));
    d=min(d,abs(sdBox(q-vec2(h.x-.045,0.),vec2(.045,.12))));
    float arc=abs(length(q-vec2(h.x-.19,0.))-.13);
    arc=q.x<h.x-.26?arc:1e3;
    d=min(d,arc);
    d=min(d,length(f)-.008);
    d=min(d,length(q-vec2(h.x-.19,0.))-.006);
  }else if(sk==1){
    vec2 h=vec2(.8,.45);
    d=abs(sdBox(f,h));
    d=min(d,max(abs(f.x),abs(f.y)-h.y));
    d=min(d,abs(length(f)-.1));
    vec2 q=vec2(abs(f.x),f.y);
    d=min(d,abs(sdBox(q-vec2(h.x-.16,0.),vec2(.16,.1))));
    d=min(d,abs(length(q-vec2(h.x-.32,0.))-.1));
    vec2 q2=abs(f);
    float tp=abs(length(q2-vec2(h.x-.08,0.))-.39);
    d=min(d,q2.x<h.x-.08?tp:sdSeg(q2,vec2(h.x-.08,.39),vec2(h.x,.39)));
    d=min(d,length(q2-vec2(h.x-.08,0.))-.012);
  }else{
    for(int i=0;i<7;i++){
      float fi=float(i);
      float dd=abs(sdRB(f,vec2(.62+fi*.045,.18+fi*.045),.18+fi*.045));
      d=min(d,dd);
    }
    d=min(d,abs(f.x-.15)+(abs(f.y)>.18&&abs(f.y)<.5?0.:1e3));
  }
  vec3 lc=mix(vec3(1.),hsv(uP3,.7,1.),uP4);
  float ln=spLine(d,lw);
  float gl=exp(-max(abs(d)-lw,0.)/.02);
  col+=lc*(ln*.9+gl*.25*uP1);
  // tactic arrows: curved runs drawn on over two bars, with a flowing dash
  float ph=bphase(8.);
  float draw=smoothstep(0.,.6,ph);
  float fadeA=1.-smoothstep(.85,1.,ph);
  float ad=1e3;float along=0.;float hd=1e3;
  for(int j=0;j<3;j++){
    float fj=float(j)+bindex(8.)*3.;
    vec2 s0=(h22(vec2(fj,1.))-.5)*vec2(1.2,.6);
    vec2 s2=s0+(h22(vec2(fj,2.))-.5)*vec2(.9,.6);
    vec2 s1=(s0+s2)*.5+(h22(vec2(fj,3.))-.5)*.35;
    vec2 prv=s0;
    for(int i=1;i<=10;i++){
      float t=float(i)/10.;if(t>draw+.1)break;
      float tt=min(t,draw);
      vec2 cur=mix(mix(s0,s1,tt),mix(s1,s2,tt),tt);
      float sd=sdSeg(f,prv,cur);
      if(sd<ad){ad=sd;along=tt;}
      prv=cur;
    }
    vec2 tip=mix(mix(s0,s1,draw),mix(s1,s2,draw),draw);
    vec2 tg=normalize(mix(s1-s0,s2-s1,draw)+1e-4);
    vec2 lq=vec2(dot(f-tip,tg),dot(f-tip,vec2(-tg.y,tg.x)));
    float head=max(abs(lq.y)-(lq.x+.04)*.55,max(lq.x,-lq.x-.04));
    hd=min(hd,head);
  }
  float dash=step(.45,fract(along*14.-uTime*1.5));
  vec3 acol=vec3(1.,.85,.3);
  float hf=smoothstep(fwidth(hd)+1e-5,-fwidth(hd)-1e-5,hd);
  col+=acol*(max(spLine(ad,.004)*mix(.55,1.,dash),hf)+exp(-min(ad,max(hd,0.))/.015)*.2)*uP5*fadeA*step(.001,draw);
  return col;
}
@style {"id":"sp-victory","label":"Victory Gold","desc":"The champions' moment: a rich gold grade, rays from above, gold confetti tumbling down and glints sparkling on the highlights.","events":[9,7,10,13,18],"weight":"medium","params":[["Gold grade",0.5],["Confetti",0.45],["Rays",0.5],["Sparkle",0.6],["Fall speed",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 c=src(uv).rgb;float l=luma(c);
  vec3 gc=gold(smoothstep(.02,.9,l))*(.25+1.1*l)+pow(l,3.)*.3;
  vec3 col=mix(c,mix(c*vec3(1.08,1.,.85),gc,.7),uP0);
  // rays from above
  vec2 rp=p-vec2(0.,.75);
  float ra=atan(rp.x,-rp.y);
  float rays=pow(vnoise(vec2(ra*9.+tmod(.05,90.),1.)),2.2)*1.3+pow(vnoise(vec2(ra*23.-tmod(.03,90.),4.)),3.)*.6;
  rays*=exp(-length(rp)*.9)*smoothstep(1.1,.2,abs(ra));
  col+=gold(.9)*rays*uP2*.5;
  // sparkle on the highlights
  vec2 g=p*70.;vec2 id=floor(g);vec2 fq=fract(g)-.5;
  float hs=h21(id);
  float tw=pow(.5+.5*sin(uTime*mix(3.,7.,hs)+hs*30.),12.);
  vec3 bc=textureLod(uSrc,(id+.5)/70./A+.5,2.).rgb;
  float hi=smoothstep(.45,.8,luma(bc))*step(.82,hs);
  vec2 ao=abs(fq);
  float star=(exp(-ao.x*30.)*exp(-ao.y*3.)+exp(-ao.y*30.)*exp(-ao.x*3.))*.8+exp(-length(fq)*14.);
  col+=gold(.95)*star*tw*hi*uP3*1.4;
  // gold confetti and foil
  for(int ly=0;ly<2;ly++){
    float fl=float(ly);
    float sc=mix(14.,26.,fl);
    vec2 q=p*sc;q.y+=tmod(mix(.6,1.3,uP4)*mix(1.4,.9,fl),256.)*sc*.12;q.x+=fl*.5;
    vec2 cid=floor(q);vec2 f=fract(q)-.5;
    float h=h21(cid+fl*9.);
    if(h>mix(.15,.75,uP1))continue;
    vec2 o=(h22(cid+3.)-.5)*.45;
    float spin=uTime*mix(2.,5.,h21(cid+1.))+h*20.;
    float flip=cos(spin);
    vec2 qq=rot(h*TAU+uTime*.6*(h-.5))*(f-o);
    float dd=sdBox(qq,vec2(.25*max(abs(flip),.06),.12));
    float cov=fillAA(dd/sc);
    vec3 cc=gold(.45+.5*abs(flip))*(.6+.6*abs(flip))+vec3(1.,.95,.8)*pow(abs(flip),30.)*.6;
    col=mix(col,cc*mix(.7,1.,fl),cov);
  }
  return col;
}
@style {"id":"sp-crowdwave","label":"Crowd Wave Light","desc":"Rows of crowd lights along the bottom rise and blaze as a stadium wave rolls across the screen in time with the music.","events":[9,1,2,13,17],"weight":"light","params":[["Rows",2,{"ints":[2,6]}],["One pass every",1,{"steps":["1 bar","2 bars","4 bars"]}],["Colour",0.12],["Tint",0.25],["Height",0.4],["Wave width",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb;
  float n=irange(uP0,2.,6.);
  float per=4.*exp2(float(opt(uP1,3)));
  float ph=bphase(per);
  float X=mix(-A.x*.5-.3,A.x*.5+.3,ph);
  float ww=mix(.08,.3,uP5);
  vec3 lc=mix(vec3(1.,.97,.92),hsv(uP2,.6,1.),uP3);
  float H=mix(.12,.4,uP4);
  float wave=exp(-pow(abs((p.x-X)/ww),2.));
  // a soft wash of light where the wave is
  col+=lc*wave*exp(-(uv.y)/max(H,.05))*.18;
  vec3 add=vec3(0.);
  for(int r=0;r<6;r++){
    float fr=float(r);if(fr>=n)break;
    float z=fr/max(n-1.,1.);                     // 0 = front row, 1 = back row
    float y0=-.5+H*mix(.12,.95,z);
    float sp=mix(.045,.018,z);
    float gx=(p.x+fr*.013)/sp;float id=floor(gx);float fx_=fract(gx)-.5;
    float hs=h11(id*1.3+fr*7.);
    float jx=(hs-.5)*.5;
    float lift=exp(-pow(abs((id*sp-X)/ww),2.));
    float ly=y0+lift*mix(.05,.02,z)*H*3.+(h11(id+fr)-.5)*sp*.6;
    vec2 d=vec2((fx_-jx)*sp,p.y-ly);
    float rad=mix(.0055,.0028,z)*(1.+lift*.5);
    float dl=length(d);
    float on=step(.15,hs);
    float bri=(.18+lift*1.3)*on;
    add+=lc*(smoothstep(rad+1.5/uRes.y,rad-1.5/uRes.y,dl)*bri*1.2+exp(-dl/(rad*3.))*bri*.35);
  }
  return col+add;
}
@style {"id":"sp-ticker","label":"Ticker Band","desc":"A glossy broadcast band with flowing chevrons and your typed word scrolling along it, at the bottom or top of the screen.","events":[9,11,10,5,13],"weight":"light","params":[["Position",0,{"steps":["Bottom","Top"]}],["Height",0.5],["Speed",0.4],["Colour",0.6],["Accent",0,{"steps":["Gold","White","Team colour"]}],["Chevrons",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;
  float bh=mix(.05,.11,uP1);
  float yc=opt(uP0,2)==0?-.5+.04+bh*.5:.5-.04-bh*.5;
  float dy=p.y-yc;
  float band=fillAA(abs(dy)-bh*.5);
  vec3 tc=hsv(uP3,.8,.55);
  int ak=opt(uP4,3);
  vec3 ac=ak==0?gold(.85):ak==1?vec3(1.):hsv(uP3,.6,1.);
  float g=dy/bh+.5;
  vec3 bc=tc*(.55+.7*g)+vec3(1.)*pow(max(1.-abs(g-.78)*5.,0.),2.)*.12;
  // the side tab with chevrons that flow in one direction
  float tabW=bh*2.2;float tx=p.x+A.x*.5;
  float inTab=step(tx,tabW);
  float chev=fract((tx-abs(dy)*.8)/(bh*.45)-uTime*mix(.5,2.,uP2));
  float cv=smoothstep(.4,.5,chev)*smoothstep(.9,.8,chev);
  vec3 tab=mix(ac*.8,ac,g)*(1.-cv*.45*uP5);
  bc=mix(bc,tab,inTab*fillAA(tx-tabW));
  float tabEdge=exp(-abs(tx-tabW)/.002)*band;
  // scrolling word, repeated with a small diamond between
  float spacing=bh*.62*4.6;
  float sx=p.x+tmod(mix(.05,.35,uP2),spacing*4096.);
  float cell=mod(sx,spacing)-spacing*.5;
  float wd=wordAt(vec2(cell,p.y),vec2(-bh*.1,yc),bh*.62);
  float dm=fillAA(abs(cell-spacing*.5+bh*.05)+abs(dy)-bh*.1);
  float txt=max(wd,dm*.9)*(1.-inTab)*smoothstep(tabW,tabW+.03,tx);
  bc=mix(bc,vec3(1.),txt);
  col=mix(col*(1.-exp(-max(abs(dy)-bh*.5,0.)/.01)*.4),bc,band);
  col+=ac*(lineAA(abs(dy)-bh*.5,.0018)*1.+tabEdge*.6);
  return col;
}

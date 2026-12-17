@family {"family":"Beams","fid":"IEBM","name":"IM Beams","kind":"source","group":"Beams & Light","desc":"IMMINENCE: stage and sky light on black: searchlights, laser fans and tunnels, sweeps, gobos, god rays, safe strobe bars, scanners, pools, curtains and a halo crown, all through drifting haze."}
@common
// ---- Beams helpers (prefix bm) ----
// one volumetric beam from o, pointing along angle a (0 = straight up, + = to the right).
// spread = how fast it widens, reach = how far before it fades, core = strength of the hot centre line.
float bmBeam(vec2 p,vec2 o,float a,float spread,float reach,float core){
  vec2 d=vec2(sin(a),cos(a));vec2 q=p-o;
  float al=dot(q,d);float pe=q.x*d.y-q.y*d.x;
  float px=1.2/uRes.y;
  float w=.004+spread*max(al,0.);
  float cone=exp(-pe*pe/(w*w)*1.8);
  float wc=w*.22+px;
  float hot=exp(-pe*pe/(wc*wc));
  float fall=smoothstep(-.004,.05,al)*exp(-max(al,0.)/max(reach,.01));
  return (cone*.6+hot*core)*fall;
}
// a laser line: no spread, a pixel-sharp core and a tight scatter halo
float bmLaser(vec2 p,vec2 o,float a,float reach){
  vec2 d=vec2(sin(a),cos(a));vec2 q=p-o;
  float al=dot(q,d);float pe=abs(q.x*d.y-q.y*d.x);
  float px=1./uRes.y;
  float core=exp(-pe*pe/(px*px*1.3));
  float halo=exp(-pe/.0035)*.32+exp(-pe/.02)*.06;
  return (core+halo)*smoothstep(-.002,.02,al)*exp(-max(al,0.)/max(reach,.01));
}
// drifting smoke: multiplies the light so beams show texture like real haze
float bmHaze(vec2 p,float amt){
  float n=fbm(p*vec2(1.7,2.6)+vec2(uTime*.045,-uTime*.12));
  float m=vnoise(p*7.+vec2(-uTime*.2,uTime*.05));
  return mix(1.,.25+1.25*n+.25*(m-.5),amt);
}
// a lamp lens seen straight on
float bmLens(vec2 p,vec2 o,float r){float l=length(p-o);return exp(-l/r)*1.4+exp(-l/(r*7.))*.25;}
vec3 bmTint(float h,float s){return hsv(h,s,1.);}
// filmic roll-off so stacked beams bloom to white instead of clipping
vec3 bmTone(vec3 c,float exposure){c=max(c,0.)*exposure;c=1.-exp(-c*1.2);
  // fine film grain that only lives in the light (black stays see-through)
  return c*(1.+(h21(gl_FragCoord.xy+fract(uTime*7.3)*vec2(97.,61.))-.5)*.06);}
@style {"id":"bm-sky","label":"Sky Trackers","desc":"Tall searchlight beams rise from below the screen and sweep the night sky through drifting haze, like a premiere or a festival skyline.","events":[1,2,7,13,18],"weight":"medium","params":[["Beams",4,{"ints":[2,12]}],["Speed",0.35],["Motion",0,{"steps":["Sweep","Cross","Wander"]}],["Beam width",0.3],["Haze",0.6],["Colour",0.58],["Tint",0.12],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,2.,12.);int mode=opt(uP2,3);
  float t=uTime*mix(.08,.9,uP1);float k=kick();
  float sp=mix(.008,.05,uP3);
  float L=0.,lens=0.;
  for(int i=0;i<12;i++){
    float fi=float(i);if(fi>=n)break;
    float u=(fi+.5)/n;float side=u-.5;
    vec2 o=vec2(side*A.x*.86,-.62);
    float a;
    if(mode==0)a=side*.5+.42*sin(t+fi*.6);
    else if(mode==1)a=-side*.9+.55*sin(t*.8)*(mod(fi,2.)<.5?1.:-1.);
    else a=side*.6+(fbm(vec2(fi*3.7,t*.35))-.5)*2.;
    L+=bmBeam(p,o,a,sp,2.2,.22)*(.85+.3*h11(fi*7.1));
    lens+=bmLens(p,o+vec2(0.,.07),.012);
  }
  float hz=bmHaze(p,uP4);
  vec3 c=bmTint(uP5,uP6);
  vec3 col=c*L*hz*(1.+k*.35)+c*lens*.5;
  // a soft sky glow where the beams pile up near the bottom
  col+=c*.05*L*exp(-(p.y+.5)*2.);
  return bmTone(col,mix(.6,2.4,uP7));
}
@style {"id":"bm-searchfan","label":"Searchlight Fan","desc":"A fan of bright searchlights from one point at the bottom opens and closes with the music, with a hot lens flare at the base.","events":[1,7,9,13,18],"weight":"medium","params":[["Beams",5,{"ints":[3,15]}],["Motion",0,{"steps":["Breathe","Open on bars","Ripple"]}],["Speed",0.4],["Fan width",0.65],["Haze",0.55],["Colour",0.1],["Tint",0.25],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,3.,15.);int mode=opt(uP1,3);
  float t=uTime*mix(.1,1.2,uP2);float k=kick();
  float open;
  if(mode==0)open=.55+.45*sin(t);
  else if(mode==1){float ph=bphase(8.);open=smoothstep(0.,.35,ph)*(1.-smoothstep(.75,1.,ph))*.9+.1;}
  else open=.8;
  float W=mix(.4,1.5,uP3)*open;
  vec2 o=vec2(0.,-.56);
  float L=0.;
  for(int i=0;i<15;i++){
    float fi=float(i);if(fi>=n)break;
    float u=n>1.?fi/(n-1.)-.5:0.;
    float a=u*W*2.;
    if(mode==2)a+=.12*sin(t*2.-fi*.9);
    L+=bmBeam(p,o,a,.03,1.8,.45);
  }
  float hz=bmHaze(p,uP4);
  vec3 c=bmTint(uP5,uP6);
  float fl=bmLens(p,o+vec2(0.,.03),.03);
  // anamorphic streak through the lens
  float streak=exp(-abs(p.y-o.y-.03)/.006)*exp(-abs(p.x)/.5)*.5;
  vec3 col=c*L*hz*(1.+k*.4)+mix(c,vec3(1.),.6)*(fl+streak)*(1.+k*.6);
  return bmTone(col,mix(.6,2.4,uP7));
}
@style {"id":"bm-laserfan","label":"Laser Fan","desc":"Pixel-sharp laser lines fan out through haze, scanning, rippling or chasing on the beat, in pure laser colours.","events":[1,2,3,18],"weight":"medium","params":[["Lines",8,{"ints":[4,24]}],["Motion",0,{"steps":["Scan","Ripple","Beat chase"]}],["Speed",0.45],["Fan width",0.6],["From",0,{"steps":["Bottom","Top","Centre"]}],["Haze",0.6],["Colour",0.33],["Rainbow",0.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,4.,24.);int mode=opt(uP1,3);int from=opt(uP4,3);
  float t=uTime*mix(.15,1.6,uP2);float k=kick();
  vec2 o=from==0?vec2(0.,-.52):from==1?vec2(0.,.52):vec2(0.);
  float base=from==1?PI:0.;
  float W=mix(.25,1.4,uP3)*(from==2?PI/1.4:1.);
  vec3 col=vec3(0.);
  float beat=bindex(1.);
  for(int i=0;i<24;i++){
    float fi=float(i);if(fi>=n)break;
    float u=n>1.?fi/(n-1.)-.5:0.;
    float a=base+u*W*2.;
    if(mode==0)a+=.35*sin(t)*(1.-abs(u));
    else if(mode==1)a+=.09*sin(t*2.5-fi*.7);
    float on=1.;
    if(mode==2){on=step(.5,h11(fi*1.7+beat*13.1))*.85+.15;on*=1.+k*.5;}
    vec3 c=hsv(uP6+uP7*u*.9,1.,1.);
    col+=c*bmLaser(p,o,a,from==2?1.4:2.6)*on;
  }
  // scatter: lasers only show where there is smoke
  float hz=bmHaze(p*1.3,uP5);
  col*=hz;
  col+=hsv(uP6,.9,1.)*bmLens(p,o,.008)*.8;
  return bmTone(col,1.6);
}
@style {"id":"bm-lasertunnel","label":"Laser Tunnel","desc":"A thin laser cone seen head-on: fine rings stream outward from the centre into a tunnel while scanning spokes turn through them.","events":[2,3,19,18],"weight":"medium","params":[["Speed",0.4],["Ring density",0.5],["Pattern",0,{"steps":["Rings","Spiral","Spokes"]}],["Spokes",3,{"ints":[3,12]}],["Twist",0.4],["Haze",0.45],["Colour",0.48],["Tint",0.9]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float t=uTime*mix(.1,1.2,uP0);float k=kick();int pat=opt(uP2,3);
  float r=max(length(p),1e-4);float ang=atan(p.y,p.x);
  float dens=mix(2.,7.,uP1);
  // perspective: rings evenly spaced in log radius, flowing outward only (one direction = no flicker pattern)
  float z=log(r)*dens;
  float ns=irange(uP3,3.,12.);
  float sp=pat==1?ang/TAU*ns:0.;
  float f=z-t*2.5+sp;
  float dz=dens/r;                       // change of f per picture unit
  float dist=abs(fract(f)-.5)/dz;        // distance to nearest ring in picture units
  float px=1./uRes.y;
  float ring=exp(-dist*dist/(px*px*1.6))+exp(-dist/.006)*.2;
  float spoke=1.;
  float rotA=ang+t*.6+uP4*2.*log(r);
  if(pat==2){float sa=abs(sin(rotA*ns*.5));float dd=sa*r/(ns*.5);spoke=exp(-dd*dd/(px*px*2.))+exp(-dd/.01)*.25;ring=ring*.35+spoke;}
  else spoke=.55+.45*cos(rotA*ns);
  float L=ring*spoke;
  // brightness: strongest in a band, fading to the centre (cone tip) and to the edges
  L*=smoothstep(.01,.12,r)*exp(-r*1.1)*1.6;
  float hz=bmHaze(p*1.5,uP5);
  vec3 c=bmTint(uP6,uP7);
  vec3 col=c*L*hz*(1.+k*.5)+c*bmLens(p,vec2(0.),.01)*.6;
  return bmTone(col,1.5);
}
@style {"id":"bm-sweep","label":"Light Sweep","desc":"A broad soft wash of light sweeps across the screen bar by bar, with a bright leading edge and a lens streak.","events":[5,6,7,11,14],"weight":"light","params":[["Timing",0,{"steps":["Every 4 beats","Every 8 beats","Free"]}],["Speed",0.4],["Width",0.45],["Angle",0.55],["Haze",0.4],["Colour",0.12],["Tint",0.2],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int tm=opt(uP0,3);float k=kick();
  float ph,dir;
  if(tm<2){float per=tm==0?4.:8.;ph=bphase(per);dir=mod(bindex(per),2.)<.5?1.:-1.;}
  else{float tt=uTime*mix(.05,.5,uP1);ph=fract(tt);dir=mod(floor(tt),2.)<.5?1.:-1.;}
  float e=ph<.5?4.*ph*ph*ph:1.-pow(-2.*ph+2.,3.)/2.;
  float ang=(uP3-.5)*1.2;
  vec2 dv=vec2(cos(ang),sin(ang));
  float span=A.x*.5;
  float x=dot(p,dv)*dir;
  float pos=mix(-span,span,e);
  float W=mix(.05,.35,uP2);
  float d=x-pos;
  float band=exp(-d*d/(W*W))*.55+exp(-max(-d,0.)/(W*2.5))*step(d,0.)*.18;
  float edge=exp(-abs(d)/.006)*.7+exp(-abs(d)/.03)*.25;
  float hz=bmHaze(p,uP4);
  vec3 c=bmTint(uP5,uP6);
  float streak=exp(-abs(p.y)/.012)*exp(-abs(d)/.15)*.6;
  vec3 col=c*(band*hz+edge*(.6+.4*hz))*(1.+k*.3)+mix(c,vec3(1.),.6)*streak;
  return bmTone(col,mix(.6,2.2,uP7));
}
@style {"id":"bm-gobo","label":"Gobo Spin","desc":"Projected gobo pools turn slowly on black, with soft focus and a faint colour fringe like real glass gobos.","events":[4,7,12,16,17],"weight":"medium","params":[["Gobo",2,{"steps":["Radial slots","Dot rings","Breakup","Starburst"]}],["Layout",0,{"steps":["Row of 3","Single","Scatter 5"]}],["Spin",0.35],["Size",0.5],["Focus",0.7],["Colour",0.1],["Tint",0.3],["Brightness",0.6]]}
float bmGoboPat(vec2 q,int g,float rotA,float seed){
  float r=length(q);float a=atan(q.y,q.x)+rotA;
  float px=mix(.07,.006,uP4);                    // soft focus widens every edge
  float m;
  if(g==0){float nn=10.;float aa=mod(a,TAU/nn)-PI/nn;float dd=r*abs(sin(aa));float w=.025+.07*r;
    m=smoothstep(w+px,w-px,dd)*smoothstep(.2-px,.2+px,r);
    m=max(m,smoothstep(px,-px,abs(r-.12)-.035));}
  else if(g==1){m=smoothstep(.1+px,.1-px,r);
    for(int j=0;j<3;j++){float rj=.3+.26*float(j);float nn=6.+float(j)*5.;
      float aa=mod(a+float(j)*.4,TAU/nn)-PI/nn;vec2 lq=vec2(r*cos(aa),r*sin(aa))-vec2(rj,0.);
      float rd=.055+.02*float(j);
      m=max(m,smoothstep(rd+px,rd-px,length(lq)));}}
  else if(g==2){vec2 rq=rot(rotA)*q;float n=fbm(rq*4.2+seed*7.)*.8+vnoise(rq*11.+seed)*.2;
    m=smoothstep(.5-px*1.5,.5+px*1.5,n);}
  else{float nn=16.;float aa=mod(a,TAU/nn)-PI/nn;float dd=r*abs(sin(aa));float w=.006+.018*r;
    m=smoothstep(w+px*.6,w-px*.6,dd)*smoothstep(.08,.16,r)+smoothstep(.09+px,.09-px,r);}
  return clamp(m,0.,1.);
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int g=opt(uP0,4);int lay=opt(uP1,3);float k=kick();
  float R=mix(.14,.42,uP3);
  float t=uTime*mix(.05,.9,uP2);
  vec3 col=vec3(0.);
  float cnt=lay==0?3.:lay==1?1.:5.;
  for(int i=0;i<5;i++){
    float fi=float(i);if(fi>=cnt)break;
    vec2 c;float rr=R;
    if(lay==0)c=vec2((fi-1.)*A.x*.3,0.);
    else if(lay==1){c=vec2(0.);rr=R*1.6;}
    else{c=vec2(sin(uTime*.11+fi*2.4)*A.x*.33,cos(uTime*.09+fi*1.7)*.26);rr=R*.8;}
    vec2 q=(p-c)/rr;
    float dir=mod(fi,2.)<.5?1.:-1.;
    float edgeW=mix(.12,.015,uP4);
    float ap=smoothstep(1.,1.-edgeW,length(q));
    if(ap<=0.)continue;
    float ra=t*dir+fi;
    // tiny radial offset per colour = chromatic fringe of a real lens
    float pr=bmGoboPat(q*1.006,g,ra,fi),pg=bmGoboPat(q,g,ra,fi),pb=bmGoboPat(q*.994,g,ra,fi);
    vec3 tint=bmTint(uP5,uP6);
    float hot=1.1-.55*length(q)+.25*exp(-dot(q,q)*6.);
    float glass=.85+.3*vnoise(q*9.+fi*5.);
    col+=vec3(pr,pg,pb)*tint*ap*hot*glass+tint*ap*.03;
  }
  col*=bmHaze(p*2.,.25)*(1.+k*.25);
  return bmTone(col,mix(.3,1.5,uP7));
}
@style {"id":"bm-shafts","label":"Volumetric Shafts","desc":"God rays pour down from a high window through thick haze, slowly shifting, with dust glittering in the light.","events":[12,16,4,7,19],"weight":"medium","params":[["Angle",0.4],["Ray detail",0.5],["Speed",0.3],["Haze",0.6],["Dust",0.5],["Colour",0.12],["Tint",0.3],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float t=uTime*mix(.03,.4,uP2);
  vec2 o=vec2((uP0-.5)*A.x*1.6,.85);
  vec2 q=p-o;float r=length(q);
  float a=atan(q.x,-q.y);                       // 0 = straight down from the source
  float det=mix(6.,26.,uP1);
  // rays: noise along the angle, slowly drifting, two scales
  float rays=fbm(vec2(a*det,t))*.7+fbm(vec2(a*det*2.3+3.,t*1.3))*.45;
  rays=smoothstep(.35,1.,rays);
  float cone=exp(-a*a*3.5);
  float fall=exp(-r*.9)*smoothstep(0.,.25,r);
  float hz=bmHaze(p,uP3);
  vec3 c=bmTint(uP5,uP6);
  vec3 col=c*(rays*1.3+.12)*cone*fall*hz*1.6;
  // dust motes lit only inside the rays
  vec2 g=p*vec2(1.,1.)*60.+vec2(uTime*.6,uTime*1.1);
  vec2 id=floor(g);vec2 f=fract(g)-.5;f-=(h22(id)-.5)*.7;
  float tw=.5+.5*sin(uTime*3.+h21(id)*30.);
  float dm=smoothstep(.09,0.,length(f))*step(.82,h21(id+3.1))*tw;
  col+=mix(c,vec3(1.),.6)*dm*rays*cone*fall*uP4*2.5;
  col+=c*bmLens(p,o,.05)*.4;
  return bmTone(col*(1.+k*.15),mix(.6,2.4,uP7));
}
@style {"id":"bm-strobebars","label":"Strobe Bars (safe)","desc":"A row of vertical light battens fires in sharp hits, chases or a smooth wave; Safe flash keeps it at 3 flashes a second or slower.","events":[1,2,3,9,18],"weight":"light","params":[["Bars",4,{"ints":[3,16]}],["Pattern",1,{"steps":["All together","Chase","Random","Smooth wave"]}],["Hit every",0,{"steps":["Beat","2 beats","Bar"]}],["Decay",0.55],["Idle glow",0.25],["Colour",0.6],["Tint",0.08],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,3.,16.);int pat=opt(uP1,4);
  float per=opt(uP2,3)==0?1.:opt(uP2,3)==1?2.:4.;
  float safe=uP7;
  float P=safePer(per,safe);
  float env=flashEnv(per,mix(18.,3.,uP3),safe);
  float evt=floor(uBeats/P);
  float cw=A.x*.92/n;
  float xi=floor((p.x+A.x*.46)/cw);
  xi=clamp(xi,0.,n-1.);
  float cx=-A.x*.46+(xi+.5)*cw;
  vec2 q=p-vec2(cx,0.);
  float bw=cw*.16;
  float d=sdRB(q,vec2(bw,.42),bw);
  float body=fillAA(d);
  float sy=fract(q.y/(bw*1.7));
  body*=.7+.3*smoothstep(0.,.18,sy)*smoothstep(1.,.82,sy);   // LED pixels along the batten
  float halo=exp(-max(d,0.)/.035)*.5+exp(-max(d,0.)/.14)*.15;
  float lvl;
  if(pat==0)lvl=env;
  else if(pat==1)lvl=env*step(abs(xi-mod(evt,n)),.5);
  else if(pat==2)lvl=env*step(abs(xi-floor(h11(evt*.731+.13)*n)),.5);
  else lvl=.5+.5*sin(uTime*2.2-xi*.7);
  lvl=max(lvl,uP4*.35);
  vec3 c=bmTint(uP5,uP6);
  // flash brightness capped below full white (LED walls are bright)
  vec3 col=c*(body*(.25+lvl*1.6)+halo*lvl*1.2);
  // tube detail: brighter core line along each batten
  col+=c*lvl*exp(-abs(q.x)/(bw*.35))*body*.4;
  return min(bmTone(col,1.3),vec3(.92));
}
@style {"id":"bm-scanner","label":"Scanner Chase","desc":"Moving-head beams hang from a top truss and chase in waves, mirrors or crossfire, each landing as a bright pool on the floor.","events":[1,3,9,13,16],"weight":"medium","params":[["Fixtures",4,{"ints":[3,12]}],["Motion",0,{"steps":["Wave","Mirror","Crossfire"]}],["Speed",0.45],["Swing",0.5],["Colours",1,{"steps":["One colour","Two colours","Rainbow"]}],["Haze",0.55],["Colour",0.55],["Second colour",0.88]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,3.,12.);int mode=opt(uP1,3);int cm=opt(uP4,3);
  float t=uTime*mix(.2,2.2,uP2);float k=kick();
  float sw=mix(.15,.75,uP3);
  float hz=bmHaze(p,uP5);
  vec3 col=vec3(0.);
  float floorY=-.44;
  for(int i=0;i<12;i++){
    float fi=float(i);if(fi>=n)break;
    float u=(fi+.5)/n-.5;
    vec2 o=vec2(u*A.x*.9,.5);
    float a;
    if(mode==0)a=sw*sin(t-fi*.55);
    else if(mode==1)a=sw*sin(t)*sign(u+1e-4);
    else a=sw*sin(t)*(mod(fi,2.)<.5?1.:-1.);
    a+=PI;                                  // pointing down
    vec3 c=cm==0?bmTint(uP6,.85):cm==1?bmTint(mod(fi,2.)<.5?uP6:uP7,.85):hsv(fi/n,.8,1.);
    float b=bmBeam(p,o,a,.045,3.,.35);
    // the pool where it meets the floor
    float hx=o.x+tan(a-PI)*(o.y-floorY)*-1.;
    hx=o.x-tan(a)*(o.y-floorY);
    vec2 fp=(p-vec2(hx,floorY))*vec2(1.,3.4);
    float pool=exp(-dot(fp,fp)/.006)*1.2;
    col+=c*(b*hz*step(floorY-.02,p.y)+pool+bmLens(p,o,.01)*.6);
  }
  return bmTone(col*(1.+k*.35),1.4);
}
@style {"id":"bm-pools","label":"Spotlight Pools","desc":"Soft follow-spot pools glide across a stage floor with faint beams dropping from above, ready for a walk-on or a first dance.","events":[4,7,16,12,8],"weight":"light","params":[["Spots",2,{"ints":[1,6]}],["Drift",0.3],["Size",0.5],["Edge",0.5],["Beams above",0.5],["Colour",0.1],["Tint",0.2],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,1.,6.);float k=kick();
  float t=uTime*mix(.02,.35,uP1);
  float R=mix(.07,.22,uP2);
  float soft=mix(.004,.08,uP3);
  vec3 col=vec3(0.);
  for(int i=0;i<6;i++){
    float fi=float(i);if(fi>=n)break;
    float u=n>1.?fi/(n-1.)-.5:0.;
    vec2 c=vec2(u*A.x*.62+.12*A.x*sin(t*1.3+fi*2.1),-.18+.12*sin(t+fi*1.3));
    vec2 q=(p-c)*vec2(1.,2.4);                     // floor perspective
    float d=length(q)-R;
    float pool=smoothstep(soft,-soft,d)*(1.-.35*smoothstep(-R,0.,d))+exp(-max(d,0.)/.05)*.12;
    vec3 tint=bmTint(uP5,uP6);
    // beam from a fixture above the frame down to the pool
    vec2 o=vec2(c.x*.6,.75);
    vec2 dv=c-o;float a=atan(dv.x,dv.y);
    float bm=bmBeam(p,o,a,R*.9/length(dv),4.,.1)*step(c.y,p.y)*uP4;
    col+=tint*(pool*1.2+bm*.5);
  }
  col*=bmHaze(p,.3)*(1.+k*.2);
  return bmTone(col,mix(.6,2.4,uP7));
}
@style {"id":"bm-curtain","label":"Light Curtain","desc":"A dense curtain of thin parallel beams falls from the top edge and ripples like fabric, with beat waves running down it.","events":[1,4,7,16,12],"weight":"medium","params":[["Density",0.5],["Motion",0,{"steps":["Ripple","Fan","Still"]}],["Speed",0.35],["Sway",0.45],["Beat wave",0.5],["Haze",0.5],["Colour",0.62],["Tint",0.35]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int mode=opt(uP1,3);float k=kick();
  float t=uTime*mix(.1,1.3,uP2);
  float N=floor(mix(10.,40.,uP0));
  float cw=A.x/N;
  float top=.5;
  float depth=top-p.y;                         // distance below the top edge
  float px=1./uRes.y;
  float L=0.;
  float base=floor((p.x+A.x*.5)/cw);
  for(int j=-2;j<=2;j++){
    float ci=base+float(j);
    float cx=-A.x*.5+(ci+.5)*cw;
    float a;
    if(mode==0)a=mix(.02,.28,uP3)*sin(t+ci*.22)*.6;
    else if(mode==1)a=(cx/(A.x*.5))*mix(.05,.5,uP3)*(.6+.4*sin(t));
    else a=0.;
    float x=cx+tan(a)*depth;
    float d=abs(p.x-x);
    float w=px*.9+depth*.0025;
    float ln=exp(-d*d/(w*w))*.9+exp(-d/.006)*.14;
    // beat wave: a bright band running down each beam on the beat
    float wv=exp(-pow((depth-uBeat*1.3)/.12,2.))*uP4*1.5*uBeatAmt;
    float vn=vnoise(vec2(ci*.45,uTime*.3));float var=(.08+1.3*vn*vn)*(.7+.3*h11(ci*3.17+7.));
    L+=ln*var*(1.+wv);
  }
  L*=exp(-depth*1.2)*smoothstep(-.01,.02,depth);
  float hz=bmHaze(p,uP5);
  vec3 c=bmTint(uP6,uP7);
  vec3 col=c*L*hz*1.2;
  col+=c*exp(-depth/.02)*.25;                  // the fixture row glowing at the top
  return bmTone(col*(1.+k*.2),1.3);
}
@style {"id":"bm-crown","label":"Beam Halo Crown","desc":"A ring of beams radiates outward from a glowing circle, turning slowly and pulsing on the beat, made for winner reveals and walk-ons.","events":[7,4,13,18,6],"weight":"medium","params":[["Beams",8,{"ints":[8,24]}],["Ring size",0.4],["Spin",0.3],["Splay",0.4],["Pulse",0.5],["Haze",0.5],["Colour",0.11],["Tint",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,8.,24.);float k=kick();
  float R=mix(.08,.26,uP1);
  float t=uTime*mix(.02,.5,uP2);
  float L=0.;
  for(int i=0;i<24;i++){
    float fi=float(i);if(fi>=n)break;
    float th=fi/n*TAU+t;
    vec2 o=R*vec2(sin(th),cos(th));
    float a=th+(uP3-.5)*1.2*sin(uTime*.4+fi*.0);
    L+=bmBeam(p,o,a,.035,1.,.4);
  }
  float r=length(p);
  float ringD=abs(r-R);
  float px=1./uRes.y;
  float ring=exp(-ringD*ringD/(px*px*4.))+exp(-ringD/.012)*.5+exp(-ringD/.06)*.15;
  float pulse=1.+k*uP4*1.2;
  float hz=bmHaze(p,uP5);
  vec3 c=bmTint(uP6,uP7);
  vec3 col=c*L*hz*pulse+mix(c,vec3(1.),.4)*ring*pulse;
  return bmTone(col,1.3);
}

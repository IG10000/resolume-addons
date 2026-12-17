@family {"family":"Particles","fid":"IEPA","name":"IM Particles","kind":"source","group":"Particles","desc":"IMMINENCE: particle worlds on black: star warp, dust, embers, snow, pollen, spark fountains, orbit swarms, beat bursts, glitter, fireflies, comets and dot rain, with real depth and soft focus."}
@common
// ---- Particles helpers (prefix pa) ----
// filmic roll-off plus fine grain that only lives in the light (black stays see-through)
vec3 paTone(vec3 c,float e){c=1.-exp(-max(c,0.)*e*1.2);return c*(1.+(h21(gl_FragCoord.xy+fract(uTime*7.3)*vec2(97.,61.))-.5)*.05);}
// soft round particle: antialiased disc plus a glow tail. d = distance, r = radius, blur = extra softness (picture units)
float paDot(float d,float r,float blur){float px=1.5/uRes.y+blur;return smoothstep(r+px,r-px,d)*(1.-blur*8.)+exp(-d/(r*1.6+px))*.3;}
// a lens bokeh disc: flat body, slightly brighter rim
float paBokeh(float d,float r,float soft){float b=smoothstep(r+soft,r-soft,d);return b*(.55+.45*smoothstep(r*.55,r,d));}
// one grid layer: xy = offset from this cell's particle (cell units), z,w = two hashes. jit = how far a particle may sit off centre
vec4 paCell(vec2 q,float seed,float jit){vec2 id=floor(q);vec2 s=id+seed*31.7;vec2 c=(h22(s+9.1)-.5)*jit;return vec4(fract(q)-.5-c,h21(s),h21(s+4.7));}
// fades a particle's glow out before the edge of its grid cell (no square edges)
float paWin(vec2 q){vec2 f=abs(fract(q)-.5);return (1.-smoothstep(.3,.5,f.x))*(1.-smoothstep(.3,.5,f.y));}
// a smooth beat surge that never jumps: grows by about 1 on every beat, fast at the start of the beat
float paSurge(){return bindex(1.)+1.-exp(-uBeat*4.);}
@style {"id":"pa-warp","label":"Starfield Warp","desc":"Stars stream out of the centre and stretch into light streaks as you fly through space, surging forward on every beat.","events":[2,3,6,18,19],"weight":"medium","params":[["Speed",0.4],["Density",0.6],["Streak",0.5],["Beat surge",0.4],["Colour",0.6],["Tint",0.2],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float r=max(length(p),1e-4);float a=atan(p.y,p.x);
  float sp=mix(.04,.5,uP0);
  float t=uTime*sp+paSurge()*uP3*.06*uBeatAmt;
  float px=1./uRes.y;
  float L=0.;vec3 col=vec3(0.);
  for(int l=0;l<4;l++){
    float fl=float(l);
    float N=floor(mix(40.,90.,uP1))+fl*37.;
    float sa=(a/TAU+.5)*N+fl*.37;
    float si=floor(sa);float sf=fract(sa)-.5;
    float h=h11(si*1.71+fl*13.1),h2=h11(si*3.13+fl*7.7);
    if(h2>mix(.35,.95,uP1))continue;
    float ph=fract(t*(.55+h2*.9)+h);
    float R=.03*exp(ph*3.9);
    float len=R*mix(.02,.45,uP2)*(.4+sp*2.);
    float dr=max(max(r-R,(R-len)-r),0.);
    float da=abs(sf-(h-.5)*.5)*TAU/N*r;
    float w=px*.7+.0025*R*(.6+h2);
    float d=length(vec2(dr,da));
    float b=smoothstep(0.,.25,ph)*(.4+.8*h2)*(1.+R);
    float s=exp(-d*d/(w*w))*b+exp(-d/(w*3.))*b*.15;
    col+=mix(vec3(1.),hsv(uP4+(h-.5)*.12,1.,1.),uP5*(.4+.6*h))*s;
  }
  col*=smoothstep(.0,.08,r);
  col+=hsv(uP4,uP5*.6,1.)*exp(-r/.05)*.08;
  return paTone(col,mix(.6,2.4,uP6));
}
@style {"id":"pa-dust","label":"Dust Motes","desc":"Warm dust floats slowly through a soft shaft of light, sharp specks up close and creamy out-of-focus discs in front.","events":[1,4,12,16,19],"weight":"medium","params":[["Amount",0.5],["Size",0.45],["Drift",0.3],["Depth blur",0.6],["Light shaft",0.6],["Colour",0.1],["Tint",0.3],["Brightness",0.55]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float t=uTime*mix(.02,.25,uP2);
  // a soft diagonal shaft: motes inside it catch the light
  float sh=exp(-pow((p.x+p.y*.55-.1)/.38,2.));
  float lit=mix(1.,.08+1.6*sh,uP4);
  vec3 tint=hsv(uP5,uP6,1.);
  vec3 col=tint*sh*uP4*.1*(.5+.8*fbm(p*2.+vec2(t,-t)));
  for(int l=0;l<3;l++){
    float fl=float(l);float z=fl/2.;                       // 0 far .. 1 near
    float sc=mix(26.,6.,z)/mix(.6,1.6,uP1);
    vec2 drift=vec2(sin(t*.7+fl)*.4+t*.3,t*(.25+fl*.1));
    vec2 q=p*sc+drift*sc*.15+vec2(fl*7.1,fl*3.3);
    q+=vec2(vnoise(q*.3+t*.5),vnoise(q*.3-t*.4+9.))*.6;
    vec4 c=paCell(q,fl*5.,.45);
    if(c.z>mix(.03,.35,uP0))continue;
    float d=length(c.xy)/sc;
    float r=mix(.0012,.012,z*z)*mix(.6,1.6,uP1)*(.6+.8*c.w);
    float blur=mix(0.,.006,z*z*uP3);
    float tw=.75+.25*sin(uTime*(1.+c.w*2.)+c.z*40.);
    float v=z>.9?paBokeh(d,r*1.8,blur+.0015)*.55:paDot(d,r,blur);
    col+=tint*mix(vec3(1.),vec3(1.,.95,.85),z)*v*tw*mix(.6,1.,1.-z*.3)*paWin(q);
  }
  return paTone(col*lit,mix(.6,2.4,uP7));
}
@style {"id":"pa-embers","label":"Rising Embers","desc":"Glowing embers rise and sway from a hot glow at the bottom, flickering and cooling from yellow to deep red as they climb.","events":[1,2,16,17,20],"weight":"medium","params":[["Amount",0.55],["Rise speed",0.45],["Size",0.45],["Sway",0.5],["Heat glow",0.35],["Colour",0.05],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float rs=mix(.05,.5,uP1);
  vec3 col=vec3(0.);
  for(int l=0;l<3;l++){
    float fl=float(l);float z=fl/2.;
    float sc=mix(30.,9.,z)/mix(.6,1.5,uP2);
    vec2 q=p*sc;
    q.y-=tmod(rs*sc*mix(.6,1.2,z),512.);
    float sway=(vnoise(vec2(q.y*.15+fl*3.,uTime*.3))-.5)*mix(0.,3.,uP3);
    q.x+=sway;
    vec4 c=paCell(q+vec2(fl*13.7,0.),fl*3.,.5);
    if(c.z>mix(.03,.3,uP0))continue;
    vec2 f=c.xy/sc;f.y*=.55;                                // stretched up a little by motion
    float d=length(f);
    float r=mix(.0015,.006,z)*mix(.6,1.5,uP2)*(.6+.8*c.w);
    float fl2=.55+.45*sin(uTime*(6.+c.w*9.)+c.z*50.)*sin(uTime*(2.3+c.z*3.)+c.w*20.);
    float hgt=clamp(uv.y+(c.w-.5)*.4,0.,1.);               // embers cool as they rise
    float temp=clamp(1.15-hgt*1.1,0.,1.)*fl2;
    vec3 ec=mix(hsv(uP5,1.,.8),mix(hsv(uP5+.06,.85,1.),vec3(1.,.95,.8),temp*temp),temp);
    col+=ec*paDot(d,r,z*.0015)*temp*1.6*paWin(q+vec2(fl*13.7,0.));
  }
  float hg=exp(-(p.y+.5)*8.)*(.6+.4*fbm(vec2(p.x*2.,uTime*.6)));
  col+=hsv(uP5,.95,1.)*hg*uP4*.6*(1.+k*.3);
  return paTone(col,mix(.6,2.4,uP6));
}
@style {"id":"pa-snow","label":"Snow Fall","desc":"Layered snowflakes drift down in the wind, tiny and crisp in the distance, big and soft right in front of the lens.","events":[4,17,18,16,12],"weight":"medium","params":[["Amount",0.5],["Fall speed",0.4],["Wind",0.55],["Size",0.45],["Depth blur",0.6],["Colour",0.58],["Tint",0.1],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float fs=mix(.04,.35,uP1);float wind=(uP2-.5)*1.2;
  vec3 tint=hsv(uP5,uP6,1.);
  vec3 col=vec3(0.);
  for(int l=0;l<4;l++){
    float fl=float(l);float z=fl/3.;
    float sc=mix(34.,5.,z)/mix(.6,1.5,uP3);
    float sp=fs*mix(.5,1.4,z);
    vec2 q=p*sc;
    q+=vec2(tmod(-wind*sp*sc,512.),tmod(sp*sc,512.));
    q.x+=sin(q.y*.35+uTime*.8+fl)*.35;
    vec4 c=paCell(q+vec2(fl*11.3,fl*5.1),fl*7.,.5);
    if(c.z>mix(.04,.45,uP0))continue;
    float d=length(c.xy)/sc;
    float r=mix(.0012,.011,z*z)*mix(.6,1.5,uP3)*(.6+.8*c.w);
    float blur=z*z*uP4*.008;
    float v=z>.95?paBokeh(d,r*1.4,blur+.002)*.7:paDot(d,r,blur);
    col+=tint*v*mix(.55,1.,z)*paWin(q+vec2(fl*11.3,fl*5.1));
  }
  return paTone(col,mix(.6,2.4,uP7));
}
@style {"id":"pa-pollen","label":"Pollen Drift","desc":"Glowing spores swirl lazily on a warm breeze, each with a bright seed and a soft halo, in two blended colours.","events":[4,19,12,17,15],"weight":"medium","params":[["Amount",0.45],["Drift",0.35],["Swirl",0.5],["Size",0.5],["Halo",0.5],["Colour",0.13],["Second colour",0.95],["Brightness",0.55]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float t=uTime*mix(.03,.3,uP1);
  vec3 col=vec3(0.);
  // the swirling breeze: a slow flow that bends every layer the same way
  vec2 flow=vec2(fbm(p*1.2+vec2(t*.4,0.)),fbm(p*1.2+vec2(4.,t*.3)))-.5;
  for(int l=0;l<3;l++){
    float fl=float(l);float z=fl/2.;
    float sc=mix(16.,5.,z)/mix(.6,1.5,uP3);
    vec2 q=(p+flow*uP2*.35)*sc+vec2(t*(1.+z)*1.5,-t*.6)*sc*.4+vec2(fl*9.,fl*2.);
    vec4 c=paCell(q,fl*4.,.4);
    if(c.z>mix(.03,.3,uP0))continue;
    float d=length(c.xy)/sc;
    float r=mix(.002,.006,z)*mix(.6,1.5,uP3)*(.6+.8*c.w);
    float breathe=.7+.3*sin(uTime*(.8+c.w)+c.z*30.);
    vec3 cc=mix(hsv(uP5,.55,1.),hsv(uP6,.55,1.),c.w);
    float halo=exp(-d/(r*mix(2.,6.,uP4)))*.35+smoothstep(r*4.,r*3.,d)*smoothstep(r*2.,r*3.2,d)*.12*uP4;
    col+=cc*(paDot(d,r,z*.002)*.9+halo)*breathe*paWin(q);
  }
  return paTone(col,mix(.6,2.4,uP7));
}
@style {"id":"pa-fountain","label":"Spark Fountain","desc":"Cold-spark fountains shoot dense glittering streaks up from the floor that slow and fade at the top, leaping higher on the beat.","events":[4,7,17,18,6],"weight":"medium","params":[["Fountains",1,{"ints":[1,4]}],["Height",0.6],["Spread",0.4],["Density",0.6],["Beat lift",0.4],["Colour",0.1],["Tint",0.45],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float nf=irange(uP0,1.,4.);float k=kick();
  float H=mix(.35,.92,uP1)*(1.+k*uP4*.3);
  float g=2.2;float v0=sqrt(2.*g*H);float tauM=v0/g;
  float gap=A.x*.8/max(nf,1.);
  float base0=clamp(floor((p.x+A.x*.4)/gap-.5),0.,nf-1.);
  float px=1./uRes.y;
  vec3 tint=hsv(uP5,uP6,1.);
  vec3 col=vec3(0.);
  float spr=mix(.05,.35,uP2);
  for(int j=0;j<2;j++){
    float fi=base0+float(j);if(fi>nf-1.)break;
    vec2 o=vec2(-A.x*.4+(fi+.5)*gap,-.5);
    float y=p.y-o.y;
    // a spark launched upward slows evenly, so in "time since launch" (tau) every spark moves at the same rate
    float vy=sqrt(max(v0*v0-2.*g*y,1e-5));
    float tau=(v0-vy)/g;
    float up=step(0.,y)*step(y,H);
    for(int l=0;l<3;l++){
      float fl=float(l);
      float Nc=floor(mix(10.,26.,uP3))+fl*7.;
      float u=(p.x-o.x)/(tau*v0*spr+.002);              // which direction (column) of the fan
      float cu=floor(u*Nc*.5+fl*.37);
      float hc=h11(cu*1.73+fi*9.+fl*31.);
      if(abs(u)>1.)continue;
      float R=mix(2.,7.,uP3)*(.6+.8*hc);                 // sparks per second in this column
      float sl=(uTime-tau)*R+hc*7.;
      float jn=floor(sl);float f=fract(sl);
      float hj=h11(jn*.61+cu*3.1+fi*5.+fl);
      if(hj>mix(.35,.8,uP3))continue;
      float dt=.07*R;                                    // streak length in launch slots
      float along=(f<dt?0.:min(f-dt,1.-f))/R*vy;
      float colW=tau*v0*spr*2./Nc;
      float cx=(cu+.5-fl*.37)/(Nc*.5);
      float across=(u-cx-(hj-.5)*.5/(Nc*.5))*(tau*v0*spr+.002);
      float d=length(vec2(along,across));
      float w=px*.8+.0006;
      float tr=tau/tauM;float fade=(1.-smoothstep(.2,.92,tr))*(1.-u*u*.8)*(f<dt?mix(1.,.35,f/dt):1.);
      float s=exp(-d*d/(w*w))+exp(-d/.003)*.12;
      col+=mix(tint,vec3(1.,.97,.9),.55)*s*fade*up*(.7+.6*hj);
    }
    col+=tint*exp(-length((p-o)*vec2(1.,2.2))/.025)*.7+tint*exp(-length((p-o)*vec2(1.5,1.))/.12)*.08;
  }
  return paTone(col,mix(.6,2.4,uP7));
}
@style {"id":"pa-orbit","label":"Orbit Swarm","desc":"Thousands of points circle a glowing core on tilted orbits, faster near the middle, as a swarm, a spiral galaxy or clean rings.","events":[6,19,2,3,14],"weight":"medium","params":[["Shape",1,{"steps":["Swarm","Galaxy","Rings"]}],["Tilt",0.55],["Speed",0.35],["Density",0.55],["Core glow",0.5],["Colour",0.6],["Colour spread",0.35],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int sh=opt(uP0,3);float k=kick();
  float tilt=mix(0.,1.25,uP1);float ct=cos(tilt);
  vec2 q=vec2(p.x,p.y/max(ct,.3));
  float r=length(q);float a=atan(q.y,q.x);
  float t=uTime*mix(.05,.6,uP2);
  float px=1./uRes.y;
  vec3 col=vec3(0.);
  for(int l=0;l<2;l++){
    float fl=float(l);
    float K=sh==2?22.:mix(38.,58.,fl);
    float band=floor(r*K+fl*.5);float rb=(band+.5-fl*.5)/K;
    float n=max(floor(TAU*rb*K),3.);
    float w=1./pow(rb+.08,1.5)*.25;
    float aa=a+t*w*(1.+fl*.3);
    float sa=aa/TAU*n;float ci=floor(sa);
    float h=h21(vec2(ci,band+fl*100.)),h2=h21(vec2(ci+.5,band*1.3+fl*50.));
    float dens=mix(.2,.9,uP3);
    if(sh==1){float ca=(ci+.5)/n*TAU-t*w*(1.+fl*.3);dens*=smoothstep(-.3,.9,cos(2.*(ca+t*.15)-log(rb+.02)*4.))*1.2;}
    if(sh==2)dens*=step(mod(band,3.),.5)*2.5;
    if(h>dens||rb>.75)continue;
    float da=(fract(sa)-.5-(h2-.5)*.5)*TAU*r/n;
    float dr=(r*K+fl*.5-band-.5-(h-.5)*.4)/K;
    vec2 dv=vec2(da,dr*ct);
    float d=length(dv);
    float near=.5-.5*sin(a);                               // front of the orbit is nearer: bigger and brighter
    float rr=(.0008+.0016*near)*(1.+h2);
    float s=exp(-d*d/(rr*rr+px*px))+exp(-d/(rr*3.+px))*.12;
    vec3 c=hsv(uP5+(rb-.3)*uP6*1.5+(h2-.5)*.06,mix(.35,.8,h2),1.);
    col+=c*s*(.5+.9*near)*smoothstep(.03,.1,rb)*(1.-smoothstep(.55,.75,rb));
  }
  float core=exp(-length(vec2(p.x,p.y/max(ct,.3)))/.05);
  col+=hsv(uP5,.4,1.)*core*uP4*.9*(1.+k*.3);
  return paTone(col,mix(.6,2.4,uP7));
}
@style {"id":"pa-burst","label":"Particle Burst (on beat)","desc":"On the beat or the bar a burst of streaking particles explodes from the centre, slows, droops and fades before the next hit.","events":[1,2,3,6,18],"weight":"medium","params":[["Hit every",1,{"steps":["Beat","2 beats","Bar","2 bars"]}],["Burst size",0.6],["Particles",0.6],["Gravity",0.35],["Streak",0.5],["Colour",0.12],["Rainbow",0.3],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int hm=opt(uP0,4);float per=hm==0?1.:hm==1?2.:hm==2?4.:8.;
  float ph=bphase(per);float evt=bindex(per);
  float age=ph*per*secPerBeat();
  float R=mix(.2,.8,uP1);
  float drag=2.4;
  float px=1./uRes.y;
  // gravity moves every particle the same: the whole burst sags
  vec2 c=vec2(0.,-.5*mix(0.,.5,uP3)*age*age);
  vec2 q=p-c;
  float r=max(length(q),1e-4);float a=atan(q.y,q.x);
  float grow=1.-exp(-age*drag);
  float fade=exp(-age*1.1)*(1.-smoothstep(.85,1.,ph));
  vec3 col=vec3(0.);
  for(int l=0;l<3;l++){
    float fl=float(l);
    float N=floor(mix(30.,80.,uP2))+fl*29.;
    float rotO=h11(evt*.37+fl)*TAU;
    float sa=((a+rotO)/TAU+.5)*N;float si=floor(sa);float sf=fract(sa)-.5;
    float h=h11(si*1.3+fl*9.+evt*.17),h2=h11(si*2.7+fl*3.+evt*.31);
    float Rp=R*grow*mix(.25,1.,h);
    float vel=R*drag*exp(-age*drag)*mix(.25,1.,h);
    float len=max(vel*mix(.02,.12,uP4),.003);
    float dr=max(max(r-Rp,(Rp-len)-r),0.);
    float da=abs(sf-(h2-.5)*.6)*TAU/N*r;
    float d=length(vec2(dr,da));
    float w=px*.8+.0012*(1.+h2);
    float s=exp(-d*d/(w*w))+exp(-d/(w*3.))*.15;
    vec3 cc=mix(hsv(uP5,.6,1.),hsv(uP5+h2,.8,1.),uP6);
    col+=cc*s*(.6+.6*h2);
  }
  col*=fade;
  col+=hsv(uP5,.5,1.)*exp(-r/.03)*exp(-age*6.)*.8;
  return paTone(col,mix(.6,2.4,uP7));
}
@style {"id":"pa-glitter","label":"Glitter Drift","desc":"Fine glitter drifts slowly down and catches the light in sharp four-point glints that pop on and off.","events":[4,7,17,8,18],"weight":"light","params":[["Amount",0.4],["Sparkle",0.5],["Glint size",0.45],["Drift",0.25],["Colour",0.12],["Tint",0.5],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float dr=mix(.01,.12,uP3);
  vec3 col=vec3(0.);
  for(int l=0;l<3;l++){
    float fl=float(l);float z=fl/2.;
    float sc=mix(40.,14.,z);
    vec2 q=p*sc+vec2(sin(uTime*.2+fl)*.5,tmod(dr*sc*mix(.6,1.2,z),512.))+fl*17.;
    vec4 c=paCell(q,fl*2.,.6);
    if(c.z>mix(.05,.4,uP0))continue;
    vec2 f=c.xy/sc;
    float rate=mix(.3,2.5,uP1)*(.5+c.w);
    float tw=pow(max(sin(uTime*rate+c.z*TAU*7.),0.),mix(18.,6.,uP1));
    float base=.12+.1*c.w;
    float L=mix(.006,.028,uP2)*mix(.6,1.,z)*(.5+tw);
    float w=1.2/uRes.y;
    // four-point glint: two crossing streaks that thin out, plus a dot
    float cr=exp(-abs(f.y)/w)*exp(-abs(f.x)/L*3.)+exp(-abs(f.x)/w)*exp(-abs(f.y)/L*3.);
    vec2 fr=rot(.785)*f;
    float cr2=(exp(-abs(fr.y)/w)*exp(-abs(fr.x)/L*6.)+exp(-abs(fr.x)/w)*exp(-abs(fr.y)/L*6.))*.35;
    float dot_=exp(-length(f)/(w*1.5));
    vec3 cc=mix(gold(.4+.6*c.w),hsv(uP4,1.,1.),1.-uP5);
    col+=cc*(dot_*(base+tw)+(cr+cr2)*tw)*(1.+k*.3)*paWin(q);
  }
  return paTone(col,mix(.6,2.4,uP6));
}
@style {"id":"pa-fireflies","label":"Fireflies","desc":"Soft green-gold fireflies wander in slow loops and glow on and off one by one, a calm summer-night mood.","events":[4,16,17,19,12],"weight":"light","params":[["Count",16,{"ints":[4,24]}],["Wander",0.5],["Blink speed",0.35],["Size",0.5],["Colour",0.2],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,4.,24.);
  float t=uTime*mix(.05,.4,uP1);
  vec3 col=vec3(0.);
  for(int i=0;i<24;i++){
    float fi=float(i);if(fi>=n)break;
    vec2 h=h22(vec2(fi,3.7));vec2 h2=h22(vec2(fi,9.1));
    vec2 c=(h-.5)*A*.85+vec2(sin(t*(1.+h2.x)+fi)+.5*sin(t*2.3*(1.+h2.y)+fi*2.),cos(t*(.8+h2.y)+fi*1.3)+.5*sin(t*1.7+fi))*.09;
    float ph=uTime*mix(.1,.6,uP2)*(.7+.6*h2.x)+h.x*10.;
    float bl=smoothstep(.05,.9,sin(ph*TAU*.5)*.5+.5);
    float d=length(p-c);
    float r=mix(.002,.006,uP3)*(.7+.6*h2.y);
    float s=smoothstep(r+.002,r-.001,d)*1.2+exp(-d/(r*3.))*.7+exp(-d/(r*12.))*.18;
    col+=mix(hsv(uP4,.85,1.),vec3(1.,1.,.85),.25*bl)*s*bl;
  }
  return paTone(col,mix(.6,2.4,uP5));
}
@style {"id":"pa-comets","label":"Comet Trails","desc":"Comets streak across the sky in a meteor shower, white-hot heads trailing long tinted tails that shed sparkling debris.","events":[2,18,19,6,17],"weight":"medium","params":[["Comets",4,{"ints":[1,8]}],["Speed",0.45],["Tail length",0.55],["Angle",0.3],["Colour",0.58],["Tint",0.5],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,1.,8.);
  float px=1./uRes.y;
  vec3 col=vec3(0.);
  float baseA=mix(-.2,1.1,uP3);
  for(int i=0;i<8;i++){
    float fi=float(i);if(fi>=n)break;
    float P=mix(4.,1.2,uP1)*(.8+.5*h11(fi*1.9));
    float tt=uTime/P+h11(fi*3.3);
    float cyc=floor(tt);float ph=fract(tt);
    float ang=baseA+(h11(cyc*1.7+fi)-.5)*.35;
    vec2 dir=vec2(cos(ang),-sin(ang));
    vec2 nrm=vec2(-dir.y,dir.x);
    float Lt=mix(.15,.8,uP2);
    float off=(h11(cyc*2.9+fi*5.)-.5)*.8;
    float span=A.x+Lt+.2;
    vec2 head=nrm*off+dir*mix(-span*.5,span*.5,ph);
    vec2 q=p-head;
    float s=-dot(q,dir);                 // distance behind the head
    float pe=dot(q,nrm);
    float u=clamp(s/Lt,0.,1.);
    float w=mix(.005,.0006,u)+px;
    float tail=exp(-pe*pe/(w*w))*pow(1.-u,1.6)*step(0.,s)*step(s,Lt);
    float glowT=exp(-abs(pe)/(w*4.))*pow(1.-u,2.)*step(0.,s)*step(s,Lt)*.25;
    // debris: sparks shed along the tail
    float cell=floor(s*90.);float dh=h11(cell+fi*13.+cyc*7.);
    float dp=pe-(dh-.5)*.02*u*2.;float dsx=fract(s*90.)-.5;
    float deb=step(.7,dh)*exp(-(dp*dp+dsx*dsx/8100.)/(px*px*2.))*(1.-u)*step(0.,s)*step(s,Lt);
    float hd=exp(-length(q)/.004)+exp(-length(q)/.02)*.25;
    vec3 tc=hsv(uP4+u*.05,uP5,1.);
    col+=vec3(1.,.98,.95)*hd+mix(vec3(1.),tc,smoothstep(0.,.3,u))*(tail+glowT)+tc*deb;
  }
  return paTone(col,mix(.6,2.4,uP6));
}
@style {"id":"pa-dotrain","label":"Data Rain (dots)","desc":"Columns of round dots rain down at different speeds, each stream led by a bright head with a fading trail; no letters or symbols.","events":[5,6,10,14,3],"weight":"light","params":[["Columns",0.5],["Speed",0.4],["Trail",0.5],["Dot size",0.5],["Glow",0.5],["Colour",0.45],["Tint",0.75],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float N=floor(mix(24.,90.,uP0));
  float cw=A.x/N;
  vec2 q=vec2((p.x+A.x*.5)/cw,(p.y+.5)/cw);
  float ci=floor(q.x);
  float rows=1./cw;
  float h=h11(ci*1.37),h2=h11(ci*7.1+3.);
  float sp=mix(3.,22.,uP1)*(.5+h);
  float Pr=rows*1.4;
  float head=rows*1.2-mod(tmod(sp,Pr)+h2*Pr,Pr);
  float ri=floor(q.y);
  float behind=ri-head;                                 // rows above the head (the trail)
  float tl=mix(4.,30.,uP2)*(.6+.8*h2);
  float b=behind<-.5?0.:exp(-max(behind,0.)/tl*2.5)*(1.-smoothstep(tl*.8,tl,behind));
  b*=.75+.25*h11(ri*3.1+ci);
  vec2 f=fract(q)-.5;
  float d=length(f)*cw;
  float r=cw*mix(.15,.38,uP3);
  float px=1.5/uRes.y;
  float dot_=smoothstep(r+px,r-px,d);
  float isHead=step(abs(behind),.5);
  vec3 c=hsv(uP5,uP6,1.);
  vec3 col=c*dot_*b*(1.+isHead*1.5)+mix(c,vec3(1.),.6)*isHead*dot_*.8;
  col+=c*exp(-d/(r*2.))*b*uP4*.35;
  return paTone(col*(1.+k*.2),mix(.6,2.4,uP7));
}

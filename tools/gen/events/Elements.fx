@family {"family":"Elements","fid":"IEEL","name":"IM Elements","kind":"source","group":"Elements","desc":"IMMINENCE: nature on the wall: a fire wall, glowing coals, water, underwater caustics, a safe lightning storm, aurora, timelapse clouds, lit smoke, lava and ice crystals."}
@common
// ---- Elements helpers (prefix el) ----
vec3 elTone(vec3 c,float e){c=1.-exp(-max(c,0.)*e*1.2);return c*(1.+(h21(gl_FragCoord.xy+fract(uTime*7.3)*vec2(97.,61.))-.5)*.05);}
// fire colour from heat 0..1 (black body: deep red, orange, yellow, white)
vec3 elFire(float x){x=clamp(x,0.,1.5);return vec3(smoothstep(.0,.45,x),smoothstep(.25,.85,x)*.85,smoothstep(.7,1.3,x)*.8)*smoothstep(0.,.15,x)*1.3;}
// recolour a fire for the other flame colours (0 natural, 1 blue gas, 2 violet, 3 green)
vec3 elFlameCol(vec3 c,int m){if(m==1)return c.bgr*vec3(.7,.9,1.2)+vec3(c.r*.05);if(m==2)return vec3(c.r*.9,c.b+c.g*.25,c.r*.95+c.g*.3);if(m==3)return vec3(c.g*.6,c.r,c.b*.6+c.g*.2);return c;}
// voronoi: x = distance to nearest point, y = edge distance (F2-F1), z = cell hash
vec3 elVor(vec2 q,float t){
  vec2 i=floor(q),f=fract(q);float d1=8.,d2=8.;float id=0.;
  for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
    vec2 g=vec2(float(x),float(y));vec2 o=h22(i+g);o=.5+.45*sin(t+o*TAU);
    float d=length(g+o-f);
    if(d<d1){d2=d1;d1=d;id=h21(i+g);}else if(d<d2)d2=d;
  }
  return vec3(d1,d2-d1,id);
}
@style {"id":"el-firewall","label":"Fire Wall","desc":"A wall of roaring flames rises from the bottom edge, licking and curling, flaring higher on the beat.","events":[1,2,9,18,16],"weight":"medium","params":[["Height",0.55],["Speed",0.5],["Turbulence",0.5],["Flame colour",0,{"steps":["Natural","Blue gas","Violet","Green"]}],["Beat flare",0.4],["Brightness",0.45]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float t=uTime*mix(.3,1.6,uP1);
  float H=mix(.25,.95,uP0)*(1.+k*uP4*.35);
  vec2 q=vec2(p.x*3.4,uv.y*1.8);
  vec2 w=vec2(fbm(q*1.3+vec2(0.,-t*1.3)),fbm(q*1.3+vec2(4.1,-t*1.1)))-.5;
  float n=fbm(q+w*mix(.4,2.2,uP2)+vec2(0.,-t*1.6));
  float n2=vnoise(q*4.+vec2(0.,-t*3.))*.25;
  float heat=(n+n2)*1.35-uv.y/H*1.15+.1;
  heat*=1.+.15*sin(p.x*3.+t);
  heat=max(heat,0.);
  vec3 c=elFire(heat*1.1);
  // soft glow over the top of the flames
  c+=elFire(.5)*smoothstep(H*1.2,0.,uv.y)*.12;
  c=elFlameCol(c,opt(uP3,4));
  return elTone(c,mix(.4,1.6,uP5));
}
@style {"id":"el-coals","label":"Ember Field","desc":"A bed of glowing coals stretches away on the floor, each piece breathing with heat between dark ash, with sparks drifting up.","events":[1,2,16,20,19],"weight":"medium","params":[["Glow",0.6],["Breathing",0.35],["Coal size",0.5],["Perspective",0.6],["Sparks",0.5],["Colour",0.04],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float hor=mix(.5,.15,uP3);                 // where the coal bed meets the dark
  float dy=hor-p.y;
  vec3 c=vec3(0.);
  if(dy>0.){
    float dep=mix(1.,.35/(dy+.05),uP3);
    vec2 q=vec2(p.x*dep,dep*mix(1.,.6,uP3)+p.y*(1.-uP3))*mix(14.,6.,uP2);
    q+=vec2(vnoise(q*.8),vnoise(q*.8+7.))*.7;
    vec3 v=elVor(q,0.);
    float br=uTime*mix(.1,.8,uP1);
    float pulse=.55+.45*sin(br*TAU*(.3+v.z*.4)+v.z*40.)*vnoise(q*.7+br);
    float core=smoothstep(.05,.0,v.x-.42)*(1.-smoothstep(0.,.5,v.x));
    float inner=smoothstep(.75,0.,v.x);
    float ash=smoothstep(.02,.12,v.y);       // dark gaps between the coals
    float crack=vnoise(q*6.+v.z*10.);
    float lvl=pow(h11(v.z*91.7),2.2);
    float heat=inner*ash*(.15+.85*lvl)*(.35+.65*pulse)*(.55+.6*crack)*mix(.4,1.2,uP0)*.8;
    c=elFire(heat)*vec3(1.,.9,.9);
    c=max(hue(c,(uP5-.04)*TAU),0.);
    c*=smoothstep(0.,.25,dy);                // fade into the distance
    c*=1.+k*.15;
  }
  // heat glow above the bed
  c+=hsv(uP5,.95,1.)*exp(-max(-dy,0.)/.1)*.12*uP0;
  // sparks
  vec2 sq=p*22.+vec2(0.,tmod(3.,512.));
  sq.x+=sin(sq.y*.4+uTime)*.4;
  vec2 id=floor(sq);vec2 f=fract(sq)-.5;f-=(h22(id)-.5)*.5;
  float hs=h21(id);
  float sp=step(1.-uP4*.12,hs)*smoothstep(.12,0.,length(f*vec2(1.,.5)))*(.5+.5*sin(uTime*9.+hs*50.));
  c+=vec3(1.,.6,.2)*sp*smoothstep(.6,-.3,p.y);
  return elTone(c,mix(.6,2.2,uP6));
}
@style {"id":"el-water","label":"Water Surface","desc":"Moving water with sparkling sun glints, seen from above or stretching to the horizon, in a colour you choose.","events":[16,19,4,12,15],"weight":"medium","params":[["View",1,{"steps":["From above","To the horizon"]}],["Wave size",0.5],["Speed",0.4],["Choppy",0.5],["Glints",0.6],["Water colour",0.55],["Depth",0.5],["Brightness",0.6]]}
float elH(vec2 q,float t,float ch){
  float h=fbm(q+vec2(t*.3,t*.2))*.6;
  h+=fbm(q*2.3-vec2(t*.4,-t*.25))*.3*ch;
  h+=sin(q.x*1.7+q.y*.6+t*1.4)*.08;
  return h;
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int view=opt(uP0,2);
  float t=uTime*mix(.2,1.5,uP2);
  float sc=mix(8.,2.5,uP1);
  vec2 q;float fade=1.;float graze=0.;
  float hor=.28;
  if(view==1){
    float dy=hor-p.y;
    if(dy<=0.){vec3 sky=hsv(uP5,.6,.12)*exp(-(p.y-hor)*4.)+vec3(.06,.05,.04)*exp(-abs(p.y-hor)/.02);return elTone(sky,1.2);}
    float z=.45/dy;
    q=vec2(p.x*z,z)*sc*.35;
    fade=smoothstep(0.,.08,dy);graze=exp(-dy*6.);
  }else q=p*sc;
  float ch=uP3;
  float e=.02;
  float h0=elH(q,t,ch),hx=elH(q+vec2(e,0.),t,ch),hy=elH(q+vec2(0.,e),t,ch);
  vec3 n=normalize(vec3(-(hx-h0)/e,-(hy-h0)/e,mix(4.,1.5,ch)));
  vec3 L=normalize(vec3(.25,.55,.8));
  vec3 V=view==1?normalize(vec3(0.,.8,.35)):vec3(0.,0.,1.);
  float spec=pow(max(dot(reflect(-L,n),V),0.),mix(60.,180.,1.-uP4));
  float fres=pow(1.-max(dot(n,V),0.),3.);
  vec3 deep=hsv(uP5,.85,mix(.35,.08,uP6));
  vec3 shallow=hsv(uP5-.04,.6,mix(.75,.3,uP6));
  vec3 c=mix(deep,shallow,smoothstep(.2,.8,h0));
  c+=vec3(.8,.9,1.)*fres*.35+hsv(uP5,.3,1.)*graze*.25;
  // glints: the sharpest highlights sparkle
  float gl=spec*(1.+3.*step(.85,h21(floor(q*40.)+floor(uTime*8.))));
  c+=vec3(1.,.97,.9)*gl*mix(.2,2.5,uP4);
  return elTone(c*fade,mix(.6,2.2,uP7));
}
@style {"id":"el-caustic","label":"Underwater Caustic Light","desc":"Dancing caustic light nets ripple over a sandy sea floor while soft sun shafts slant down through blue water.","events":[16,19,4,12,15],"weight":"medium","params":[["Scale",0.5],["Speed",0.4],["Sun shafts",0.55],["Water colour",0.54],["Sharpness",0.5],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float t=uTime*mix(.2,1.4,uP1);
  float sc=mix(9.,3.,uP0);
  // floor in gentle perspective: lower part of the picture
  float fy=.15-p.y;
  float z=fy>0.?.4/(fy+.25):.4/.25;
  vec2 q=vec2(p.x*z,z+p.y*.3)*sc;
  vec2 w=q+vec2(vnoise(q*.5+t*.2),vnoise(q*.5-t*.2+5.))*1.2;
  vec3 v1=elVor(w,t*.8),v2=elVor(w*1.35+7.,t*.9+2.);
  float sh=mix(10.,26.,uP4);
  float cau=exp(-v1.y*sh)+exp(-v2.y*sh)*.8;
  cau=cau*cau*.6;
  vec3 water=hsv(uP3,.85,.45);
  vec3 sand=mix(vec3(.25,.22,.16),water*.8,.45);
  float flr=smoothstep(-.05,.12,fy);
  vec3 c=mix(water*mix(.15,.6,uv.y),sand*(.5+.5*smoothstep(.4,0.,uv.y)),flr);
  c+=mix(hsv(uP3,.35,1.),vec3(1.),.3)*cau*flr*(.6+.4*smoothstep(.6,0.,uv.y));
  // sun shafts from the surface
  float sx=p.x+p.y*.35;
  float rays=fbm(vec2(sx*6.,t*.15))*.7+fbm(vec2(sx*14.,t*.25+3.))*.3;
  rays=smoothstep(.45,.9,rays)*smoothstep(-.6,.5,p.y);
  c+=hsv(uP3,.4,1.)*rays*uP2*.7;
  c+=hsv(uP3,.5,1.)*exp(-(.5-p.y)*3.)*.15;
  return elTone(c*(1.+k*.1),mix(.6,2.2,uP5));
}
@style {"id":"el-storm","label":"Lightning Storm (safe)","desc":"Heavy storm clouds roll overhead and branching lightning strikes on the beat; Safe flash keeps strikes to 3 a second or slower.","events":[1,2,9,16,18],"weight":"medium","params":[["Strike every",1,{"steps":["Beat","2 beats","Bar","2 bars"]}],["Chance",0.7],["Branches",0.5],["Cloud glow",0.5],["Cloud speed",0.3],["Colour",0.62],["Safe flash",1,"toggle"]]}
float elBoltX(float y,float seed,float x0){return x0+(fbm(vec2(y*2.5,seed*7.1))-.5)*.5+(vnoise(vec2(y*22.,seed*3.3))-.5)*.05+(vnoise(vec2(y*70.,seed))-.5)*.012;}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int ev=opt(uP0,4);float per=ev==0?1.:ev==1?2.:ev==2?4.:8.;
  float safe=uP6;
  float P=safePer(per,safe);
  float evt=floor(uBeats/P);
  float env=flashEnv(per,7.,safe);
  float strike=step(h11(evt*.913+.17),mix(.2,1.,uP1));
  env*=strike;
  float t=uTime*mix(.02,.25,uP4);
  // clouds
  vec2 cq=vec2(p.x*1.4+t,p.y*2.2);
  float cl=fbm(cq+vec2(fbm(cq*1.5+t),0.)*.8);
  float cover=smoothstep(.0,.6,p.y+.1)*.8+.2;
  vec3 tint=hsv(uP5,.35,1.);
  vec3 c=mix(vec3(.02,.025,.04),vec3(.16,.18,.24),cl*cl*1.4)*cover;
  c+=vec3(.05,.06,.09)*smoothstep(.5,.8,cl)*cover;
  // the bolt
  float x0=(h11(evt*1.37)-.5)*A.x*.75;
  float yEnd=-.5+h11(evt*2.1)*.35;
  float bx=elBoltX(p.y,evt,x0);
  float d=abs(p.x-bx);
  float inY=smoothstep(yEnd-.01,yEnd+.02,p.y);
  float px=1./uRes.y;
  float bolt=(exp(-d*d/(px*px*2.5))+exp(-d/.006)*.35+exp(-d/.05)*.12)*inY;
  // branches split off sideways and fade
  float br=0.;
  for(int i=0;i<3;i++){
    float fi=float(i);if(fi>=floor(uP2*3.99))break;
    float yb=mix(.35,-.2,h11(evt*3.1+fi));float dir=h11(evt*5.7+fi)>.5?1.:-1.;
    float len=mix(.15,.35,h11(evt+fi*9.));
    float dyb=yb-p.y;
    if(dyb>0.&&dyb<len){
      float xb=elBoltX(yb,evt,x0)+dir*dyb*.7+(vnoise(vec2(p.y*30.,evt+fi*5.))-.5)*.05;
      float db=abs(p.x-xb);
      br+=(exp(-db*db/(px*px*1.5))*.8+exp(-db/.005)*.25)*(1.-dyb/len);
    }
  }
  vec3 boltc=mix(vec3(1.),tint,.35);
  float aft=flashEnv(per,2.2,safe)*strike*.3;
  c+=boltc*(bolt+br)*max(env,aft);
  // clouds light up near the strike (capped: never a full-screen white flash)
  float near=exp(-abs(p.x-x0)/.6);
  c+=tint*cl*cover*env*near*mix(.15,.6,uP3);
  // faint distant flicker that never flashes
  c+=tint*cl*cover*.04*(.5+.5*sin(uTime*.7));
  return min(elTone(c,1.4),vec3(.95));
}
@style {"id":"el-aurora","label":"Aurora Sky","desc":"Shimmering aurora curtains ripple across a starry night sky above a dark ridge, green at the hem and violet at the top.","events":[16,19,4,12,18],"weight":"medium","params":[["Speed",0.3],["Curtains",1,{"ints":[1,3]}],["Ray detail",0.5],["Colour",0.38],["Top colour",0.78],["Stars",0.5],["Ridge",1,"toggle"],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float t=uTime*mix(.03,.35,uP0);
  float nc=irange(uP1,1.,3.);
  vec3 c=vec3(0.);
  for(int i=0;i<3;i++){
    float fi=float(i);if(fi>=nc)break;
    float base=-.02+fi*.12;
    float f=base+(fbm(vec2(p.x*.7+t*.5+fi*3.,fi))-.5)*.35+.04*sin(p.x*2.3+t*2.+fi);
    float dy=p.y-f;
    float hem=smoothstep(-.015,.005,dy);
    float up=exp(-max(dy,0.)/mix(.12,.28,h11(fi+3.)));
    float xr=p.x*mix(18.,60.,uP2)+fbm(vec2(p.x*2.,t))*6.;
    float rays=.35+.65*smoothstep(.25,.9,fbm(vec2(xr,t*.6+fi*4.)));
    float I=hem*up*rays*(.65+.35*sin(p.x*1.3+t*1.5+fi*2.));
    vec3 cc=mix(hsv(uP3,.8,1.),hsv(uP4,.7,1.),smoothstep(.0,.25,dy));
    c+=cc*I*(1.-fi*.2);
  }
  // stars
  vec2 sq=p*90.;vec2 id=floor(sq);vec2 f=fract(sq)-.5;f-=(h22(id)-.5)*.6;
  float hs=h21(id);
  float st=step(1.-uP5*.12,hs)*smoothstep(.12,0.,length(f))*(.6+.4*sin(uTime*(1.+hs*3.)+hs*40.));
  c+=vec3(.9,.95,1.)*st*.8;
  c+=hsv(uP3,.6,1.)*.03*exp(-(p.y+.2)*3.);
  if(uP6>.5){
    float ridge=-.33+(fbm(vec2(p.x*1.5,1.))-.5)*.25+vnoise(vec2(p.x*9.,2.))*.03;
    c*=smoothstep(ridge-.002,ridge+.004,p.y);
  }
  return elTone(c,mix(.6,2.2,uP7));
}
@style {"id":"el-clouds","label":"Clouds Timelapse","desc":"Lit clouds race across the sky in timelapse, with real light and shade from the sun, by day, at sunset or under the moon.","events":[19,4,12,16,6],"weight":"medium","params":[["Sky",1,{"steps":["Day","Sunset","Night"]}],["Speed",0.45],["Cover",0.5],["Detail",0.5],["Sun glow",0.5],["Sun height",0.6],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int sky=opt(uP0,3);
  float t=uTime*mix(.02,.4,uP1);
  vec2 sun=vec2(A.x*.25,mix(-.3,.45,uP5));
  vec3 top,bot,sunc,lit,shade;
  if(sky==0){top=vec3(.12,.32,.75);bot=vec3(.55,.72,.95);sunc=vec3(1.,.95,.85);lit=vec3(1.);shade=vec3(.45,.52,.65);}
  else if(sky==1){top=vec3(.12,.12,.35);bot=vec3(1.,.5,.25);sunc=vec3(1.,.6,.3);lit=vec3(1.,.75,.55);shade=vec3(.3,.2,.35);}
  else{top=vec3(.01,.02,.06);bot=vec3(.05,.08,.16);sunc=vec3(.75,.85,1.);lit=vec3(.55,.62,.75);shade=vec3(.04,.05,.09);}
  vec3 c=mix(bot,top,smoothstep(-.5,.5,p.y));
  float sd=length(p-sun);
  c+=sunc*(exp(-sd/.25)*.35+exp(-sd/.04)*.8)*uP4;
  vec2 q=vec2(p.x*1.6+t,p.y*2.6);
  float det=mix(.5,1.,uP3);
  vec2 wq=q+vec2(fbm(q*.7+t*.3),fbm(q*.7+3.-t*.2))*.8;
  float d=fbm(wq)*.75+fbm(wq*2.7+t)*.25*det;
  float cov=mix(.62,.32,uP2);
  float dens=smoothstep(cov,cov+.25,d);
  // light: compare with the density a little toward the sun
  vec2 ld=normalize(sun-p)*.035;
  float d2=fbm(wq+ld*vec2(1.6,2.6))*.75+fbm((wq+ld*vec2(1.6,2.6))*2.7+t)*.25*det;
  float lgt=clamp(.55+(d-d2)*5.,0.,1.);
  vec3 cc=mix(shade,lit,lgt)+sunc*exp(-sd/.3)*.5*(1.-dens)*uP4;
  c=mix(c,cc,dens);
  return elTone(c,mix(.6,2.2,uP6));
}
@style {"id":"el-smoke","label":"Smoke Plumes","desc":"Thick billowing plumes rise from the floor, lit from below in stage colours, swelling and curling as they climb.","events":[1,2,16,9,3],"weight":"heavy","params":[["Plumes",2,{"ints":[1,5]}],["Rise",0.45],["Density",0.55],["Spread",0.5],["Billow",0.5],["Light colour",0.6],["Second colour",0.9],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float n=irange(uP0,1.,5.);
  float t=uTime*mix(.08,.6,uP1);
  vec3 c=vec3(0.);
  float y=uv.y;
  vec2 q=vec2(p.x*2.,p.y*2.)-vec2(0.,t);
  vec2 w=q+vec2(fbm(q*1.2+t*.2),fbm(q*1.2+5.-t*.15))*mix(.3,1.6,uP4);
  float tex=fbm(w*1.6)*.7+fbm(w*3.4+t*.5)*.3;
  float texL=fbm((w+vec2(0.,-.06))*1.6)*.7+fbm((w+vec2(0.,-.06))*3.4+t*.5)*.3;
  for(int i=0;i<5;i++){
    float fi=float(i);if(fi>=n)break;
    float xc=(n>1.?(fi/(n-1.)-.5)*A.x*.7:0.)+.08*sin(t*.7+fi*2.+p.y*2.);
    float wdt=mix(.05,.16,uP3)+y*mix(.15,.45,uP3);
    float dx=(p.x-xc)/wdt;
    float m=exp(-dx*dx*1.4)*smoothstep(1.1,.3,y);
    float dens=smoothstep(.25,.75,tex*m*1.6+m*.35)*mix(.4,1.2,uP2);
    // lit from below: brighter low down and on the lower edges of each billow
    float lgt=.55+clamp((tex-texL)*6.,-.4,.6);
    vec3 lc=mix(hsv(uP5,.8,1.),hsv(uP6,.8,1.),mod(fi,2.));
    c+=lc*dens*lgt*mix(1.2,.35,y)*(1.+k*.15);
  }
  return elTone(c,mix(.6,2.2,uP7));
}
@style {"id":"el-lava","label":"Lava Flow","desc":"Molten rock creeps downward: dark cooling crust plates drift apart over a bright orange river that pulses with heat.","events":[1,2,3,16,19],"weight":"medium","params":[["Flow speed",0.35],["Scale",0.5],["Crust",0.5],["Glow",0.6],["Colour",0.04],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float t=uTime*mix(.03,.35,uP0);
  float sc=mix(6.,2.,uP1);
  vec2 q=p*sc+vec2(0.,t*1.5);
  vec2 w=warp(q,t*3.,1.6);
  vec3 v=elVor(w*1.4,t*.5);
  float n=fbm(w*2.+t*.5);
  float crack=1.-smoothstep(0.,mix(.05,.22,1.-uP2),v.y);           // liquid between plates
  float plate=smoothstep(.1,.5,v.y)*(.7+.3*n);
  float hot=crack*(.7+.6*n)+(1.-plate)*.25*n;
  hot+=smoothstep(.65,.9,fbm(w*.8-t))*.6;                       // open pools of molten rock
  hot*=mix(.6,1.5,uP3)*(1.+.15*sin(uTime*1.3+n*6.))*(1.+k*.1);
  vec3 c=elFire(hot);
  c=max(hue(c,(uP4-.04)*TAU),0.);
  c+=vec3(.06,.03,.025)*plate*n;                                // the crust, barely lit
  return elTone(c,mix(.6,2.2,uP5));
}
@style {"id":"el-ice","label":"Ice Crystals","desc":"Six-armed ice crystals glint and turn slowly over a frosted, faceted glass texture, cold blue and white.","events":[4,17,18,16,7],"weight":"medium","params":[["Crystals",3,{"ints":[1,6]}],["Frost",0.35],["Sparkle",0.5],["Spin",0.2],["Size",0.5],["Colour",0.56],["Brightness",0.6]]}
float elFlake(vec2 q,float R){
  float a=atan(q.y,q.x);float r=length(q);
  a=mod(a,PI/3.)-PI/6.;
  vec2 f=r*vec2(cos(a),abs(sin(a)));
  float d=sdSeg(f,vec2(0.),vec2(R,0.));
  for(int j=1;j<=3;j++){
    float bx=R*float(j)/4.2;float L=R*(.5-.11*float(j));
    d=min(d,sdSeg(f,vec2(bx,0.),vec2(bx,0.)+L*vec2(.5,.866)));
  }
  d=min(d,abs(length(f)-R*.18));
  return d;
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float n=irange(uP0,1.,6.);
  vec3 ice=hsv(uP5,.45,1.);
  // frosted facets
  vec3 v=elVor(p*7.,0.);
  vec3 v2=elVor(p*19.+3.,0.);
  float fr=uP1;
  vec3 c=ice*(.05+.1*v.z)*fr+ice*exp(-v.y*40.)*.35*fr+vec3(.8,.9,1.)*exp(-v2.y*60.)*.12*fr;
  c+=ice*.12*fr*fbm(p*4.)*smoothstep(.9,.2,length(p*vec2(.6,1.)));
  float px=1./uRes.y;
  for(int i=0;i<6;i++){
    float fi=float(i);if(fi>=n)break;
    vec2 ctr=n>1.?vec2((h11(fi*3.1)-.5)*A.x*.8,(h11(fi*7.3)-.5)*.7):vec2(0.);
    float R=mix(.08,.3,uP4)*mix(.6,1.,h11(fi*5.)) *(n>1.?1.:1.5);
    vec2 q=rot(uTime*mix(0.,.3,uP3)*(mod(fi,2.)<.5?1.:-1.)+fi)*(p-ctr);
    if(length(q)>R*1.6)continue;
    float d=elFlake(q,R);
    float w=R*.012+px;
    c+=mix(ice,vec3(1.),.6)*(exp(-d*d/(w*w))+exp(-d/(R*.06))*.35);
  }
  // glints
  vec2 g=p*45.;vec2 id=floor(g);vec2 f=fract(g)-.5;
  float hs=h21(id);
  float tw=pow(max(sin(uTime*1.5*(.5+hs)+hs*60.),0.),20.)*step(1.-uP2*.25,hs);
  float gl=exp(-abs(f.x)*60.)*exp(-abs(f.y)*8.)+exp(-abs(f.y)*60.)*exp(-abs(f.x)*8.);
  c+=vec3(1.)*gl*tw*(1.+k*.3);
  return elTone(c,mix(.6,2.2,uP6));
}

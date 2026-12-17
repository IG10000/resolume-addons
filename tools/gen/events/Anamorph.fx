@family {"family":"Anamorph","fid":"IEAN","name":"IM Anamorphic","kind":"source","group":"3D Illusion","desc":"IMMINENCE: forced-perspective 3D illusions for corner LED walls (outside building corners, inside room corners or a flat wall): a deep room, a floating cube, a wave behind glass, an infinity mirror room, a diorama window, rising pillars, bouncing balls and a wall that breaks open. Set the corner position and the viewer's spot so it lines up for your audience."}
@common
// ---- Anamorphic helpers (prefix an) ----
// The picture is folded onto the real screen: Outside corner (a building edge pointing at you), Inside corner
// (two walls of a room meeting away from you) or Flat. Each pixel is a point on that physical surface; we look at it
// from the viewer's spot and draw what lies behind (or in front of) the surface along that line of sight.
vec3 AN_E,AN_P,AN_rd,AN_e1,AN_e2,AN_lo,AN_hi,AN_N,AN_dL,AN_dR,AN_nL,AN_nR;
float AN_tS,AN_tX,AN_xf,AN_Ll,AN_Lr,AN_md;int AN_mode;
const float AN_R2=.70710678;
const vec3 AN_L=vec3(-.4740,.7110,.5195);
void anWalls(int m){
  if(m==0){AN_dL=vec3(-AN_R2,0.,-AN_R2);AN_dR=vec3(AN_R2,0.,-AN_R2);AN_nL=vec3(-AN_R2,0.,AN_R2);AN_nR=vec3(AN_R2,0.,AN_R2);}
  else if(m==1){AN_dL=vec3(-AN_R2,0.,AN_R2);AN_dR=vec3(AN_R2,0.,AN_R2);AN_nL=vec3(AN_R2,0.,AN_R2);AN_nR=vec3(-AN_R2,0.,AN_R2);}
  else{AN_dL=vec3(-1.,0.,0.);AN_dR=vec3(1.,0.,0.);AN_nL=vec3(0.,0.,1.);AN_nR=AN_nL;}
}
// the physical screen point for picture x (0..width) and y (-.5..5); t = rightward along the wall, n = wall normal (toward the viewer)
vec3 anWallPt(float x,float y,out vec3 t,out vec3 n){
  if(x<AN_xf){t=-AN_dL;n=AN_nL;return AN_dL*(AN_xf-x)+vec3(0.,y,0.);}
  t=AN_dR;n=AN_nR;return AN_dR*(x-AN_xf)+vec3(0.,y,0.);
}
// signed distance to the screen surface: + on the viewer's side, - behind the screen
float anScreenSD(vec3 X){float a=dot(X,AN_nL),b=dot(X,AN_nR);return AN_mode==0?max(a,b):AN_mode==1?min(a,b):a;}
// leaving the cavity (a box in the walls' own frame) along a ray: distance, inward face normal, local hit point
float anBoxExit(vec3 ro,vec3 rd,out vec3 nrm,out vec3 hl){
  vec3 o=vec3(dot(ro,AN_e1),ro.y,dot(ro,AN_e2));
  vec3 d=vec3(dot(rd,AN_e1),rd.y,dot(rd,AN_e2));
  d=mix(d,vec3(1e-6),step(abs(d),vec3(1e-6)));
  vec3 t1=(AN_lo-o)/d,t2=(AN_hi-o)/d;vec3 tf=max(t1,t2);
  float t;vec3 ln;
  if(tf.x<tf.y&&tf.x<tf.z){t=tf.x;ln=vec3(-sign(d.x),0.,0.);}
  else if(tf.y<tf.z){t=tf.y;ln=vec3(0.,-sign(d.y),0.);}
  else{t=tf.z;ln=vec3(0.,0.,-sign(d.z));}
  nrm=AN_e1*ln.x+vec3(0.,ln.y,0.)+AN_e2*ln.z;hl=o+d*t;return t;
}
// mode: 0 outside corner, 1 inside corner, 2 flat. fold: where the corner is (0..1 across). vd, vh: viewer distance and height. depth: cavity depth.
void anSetup(vec2 uv,int mode,float fold,float vd,float vh,float depth){
  AN_mode=mode;vec2 A=aspect();
  AN_xf=clamp(fold,.05,.95)*A.x;AN_Ll=AN_xf;AN_Lr=A.x-AN_xf;
  anWalls(mode);
  vec3 t,n;AN_P=anWallPt(uv.x*A.x,uv.y-.5,t,n);AN_N=n;
  AN_E=vec3(0.,mix(-.6,.6,vh),mix(1.2,5.,vd));
  AN_rd=normalize(AN_P-AN_E);AN_tS=length(AN_P-AN_E);
  float k=mix(1.,2.2,depth),dp=mix(.25,1.8,depth);
  if(mode==0){AN_e1=AN_nR;AN_e2=AN_nL;AN_lo=vec3(-AN_Ll*k,-.5,-AN_Lr*k);AN_hi=vec3(0.,.5,0.);AN_md=min(AN_Ll,AN_Lr)*k;}
  else if(mode==1){AN_e1=AN_nL;AN_e2=AN_nR;AN_lo=vec3(-dp,-.5,-dp);AN_hi=vec3(AN_Lr,.5,AN_Ll);AN_md=dp;}
  else{AN_e1=vec3(1.,0.,0.);AN_e2=vec3(0.,0.,1.);AN_lo=vec3(-AN_xf,-.5,-dp);AN_hi=vec3(A.x-AN_xf,.5,0.);AN_md=dp;}
  vec3 nr,hl;AN_tX=max(anBoxExit(AN_E,AN_rd,nr,hl),AN_tS);
}
// world point at the middle of the cavity, a little behind the screen
vec3 anCentre(){vec3 c=(AN_lo+AN_hi)*.5;return AN_e1*c.x+vec3(0.,c.y,0.)+AN_e2*c.z;}
// the cavity's inner surface: fine light grid lines, darker corners, fading with depth
vec3 anRoom(vec3 ro,vec3 rd,float grid,vec3 col,out vec3 hp,out vec3 nrm,out float t){
  vec3 hl;t=anBoxExit(ro,rd,nrm,hl);hp=ro+rd*t;
  vec3 ln=vec3(dot(nrm,AN_e1),nrm.y,dot(nrm,AN_e2));
  vec3 msk=1.-abs(ln);
  float pw=t/max(AN_tS,.1)/uRes.y*grid*1.6/max(abs(dot(rd,nrm)),.2);
  vec3 d=abs(fract(hl*grid+.5)-.5);
  vec3 la=smoothstep(vec3(pw),vec3(0.),d)*msk;
  float line=max(max(la.x,la.y),la.z);
  float halo=max(max(exp(-d.x*12.)*msk.x,exp(-d.y*12.)*msk.y),exp(-d.z*12.)*msk.z);
  vec3 e=min(hl-AN_lo,AN_hi-hl)+abs(ln)*9.;
  float ed=min(min(e.x,e.y),e.z);
  float ao=.3+.7*smoothstep(0.,.3,ed);
  float edge=smoothstep(pw/grid*1.5,0.,ed);
  float fade=exp(-max(t-AN_tS,0.)*.55);
  float fl=ln.y>.5?1.25:1.;
  return (col*(.045*ao+line*.8+halo*.1)+col*edge*.7)*fade*fl;
}
// simple studio surroundings for shiny objects
vec3 anEnv(vec3 r,vec3 col){
  float sky=smoothstep(-.25,.9,r.y);
  vec3 c=mix(vec3(.008),col*.22+.03,sky);
  c+=vec3(1.)*exp(-pow((r.y-.5)/.07,2.))*smoothstep(.15,.7,abs(r.x))*.8;
  c+=vec3(1.)*pow(max(dot(r,AN_L),0.),80.)*2.5;
  return c;
}
float anFres(vec3 n,vec3 v){return pow(1.-clamp(dot(n,-v),0.,1.),5.);}
vec3 anTone(vec3 c){return 1.-exp(-max(c,0.)*1.15);}
float anRBox(vec3 p,vec3 b,float r){vec3 q=abs(p)-b+r;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r;}
@style {"id":"an-room","label":"Corner Room Box","desc":"The wall seems to open into a deep glowing room behind the screen, lined with light grids, with frames of light rushing toward you on the beat.","events":[6,14,15,19],"weight":"medium","params":[["Room depth",0.5],["Grid",0.4],["Colour",0.55],["Beat frames",0.6],["Screen",0,{"steps":["Outside corner","Inside corner","Flat wall"]}],["Corner at",0.5],["Viewer distance",0.35],["Viewer height",0.4]]}
vec3 fx(vec2 uv){
  anSetup(uv,opt(uP4,3),uP5,uP6,uP7,uP0);
  vec3 col=hsv(uP2,.65,1.);
  vec3 hp,nrm;float t;
  vec3 c=anRoom(AN_E,AN_rd,mix(2.,12.,uP1),col,hp,nrm,t);
  float bd=-anScreenSD(hp);
  float fade=exp(-max(t-AN_tS,0.)*.4);
  for(int i=0;i<2;i++){
    float ph=fract(uBeats/2.+float(i)*.5);
    float pos=(1.-ph)*AN_md;
    float fr=exp(-abs(bd-pos)/.01)*smoothstep(0.,.12,ph)*(1.-ph*.5);
    c+=mix(col,vec3(1.),.45)*fr*uP3*1.3*fade;
  }
  c+=col*.06*smoothstep(0.,AN_md,bd)*(1.+kick()*.5);
  return anTone(c);
}
@style {"id":"an-cube","label":"Floating Cube","desc":"A huge rounded cube hangs at the corner and turns slowly, half inside the building and half popping out at you; chrome, glowing glass or neon edges.","events":[6,14,15,19],"weight":"heavy","params":[["Size",0.5],["Pop out",0.6],["Material",0,{"steps":["Chrome","Glowing glass","Neon edges"]}],["Colour",0.58],["Screen",0,{"steps":["Outside corner","Inside corner","Flat wall"]}],["Corner at",0.5],["Viewer distance",0.35],["Viewer height",0.4]]}
vec3 AN_O;float AN_sz,AN_a1,AN_a2;
vec3 anCubeQ(vec3 p){vec3 q=p-AN_O;q.xz=rot(AN_a1)*q.xz;q.xy=rot(AN_a2)*q.xy;return q;}
float anMapC(vec3 p){return anRBox(anCubeQ(p),vec3(AN_sz),AN_sz*.14);}
vec3 anNormC(vec3 p){vec2 e=vec2(.0015,-.0015);
  return normalize(e.xyy*anMapC(p+e.xyy)+e.yyx*anMapC(p+e.yyx)+e.yxy*anMapC(p+e.yxy)+e.xxx*anMapC(p+e.xxx));}
vec3 fx(vec2 uv){
  anSetup(uv,opt(uP4,3),uP5,uP6,uP7,.55);
  vec3 col=hsv(uP3,.6,1.);
  AN_sz=mix(.08,.24,uP0);
  float tt=tmod(.25,TAU*40.);
  AN_O=vec3(0.,sin(tt*.9)*.03,mix(-.45,.3,uP1)*AN_sz*2.2);
  AN_a1=tt*.6+smoothstep(0.,.3,bphase(16.))*PI*.5+bindex(16.)*PI*.5;AN_a2=.45+sin(tt*.4)*.25;
  vec3 hp,nrm;float tr;
  vec3 c=anRoom(AN_E,AN_rd,6.,col*.6,hp,nrm,tr);
  float sh=anMapC(hp);
  c*=mix(.25,1.,smoothstep(0.,AN_sz*1.4,sh));
  int mat=opt(uP2,3);
  if(mat>0)c+=col*exp(-max(sh,0.)/(AN_sz*.8))*.25;
  vec3 oc=AN_E-AN_O;float bb=dot(oc,AN_rd);float hh=bb*bb-dot(oc,oc)+AN_sz*AN_sz*3.1;
  float t=-bb-sqrt(max(hh,0.));bool hit=false;
  if(hh>0.){
    for(int i=0;i<24;i++){
      float d=anMapC(AN_E+AN_rd*t);
      if(d<.0008*t){hit=true;break;}
      t+=d;if(t>tr)break;
    }
  }
  if(hit&&t<tr){
    vec3 p=AN_E+AN_rd*t;vec3 n=anNormC(p);vec3 r=reflect(AN_rd,n);float fr=anFres(n,AN_rd);
    vec3 q=abs(anCubeQ(p))/AN_sz;
    vec3 sq=vec3(min(q.x,q.y),min(max(q.x,q.y),q.z),max(max(q.x,q.y),q.z));
    float mid=q.x+q.y+q.z-min(min(q.x,q.y),q.z)-max(max(q.x,q.y),q.z);
    float ed=max((1.-mid)-.04,0.)*AN_sz;
    float dif=max(dot(n,AN_L),0.);
    vec3 s;vec3 h2,n2;float t2;
    if(mat==0){vec3 rr=anRoom(p,r,6.,col*.6,h2,n2,t2);s=(rr*1.6+anEnv(r,col)*.7)*mix(vec3(.8,.84,.92),vec3(1.),fr)+col*dif*.03;}
    else if(mat==1){vec3 rf=refract(AN_rd,n,.88);vec3 bk=anRoom(p,rf,6.,col*.6,h2,n2,t2);
      s=bk*mix(vec3(1.),col,.4)*1.3+col*(.06+1.1*fr+.12*dif)+anEnv(r,col)*.5*fr+mix(col,vec3(1.),.3)*exp(-ed/(AN_sz*.06))*.7;}
    else{s=vec3(.012)+col*dif*.03+anEnv(r,col)*.08;s+=mix(col,vec3(1.),.35)*(exp(-ed/.004)*1.4+exp(-ed/.03)*.35)*(1.+kick()*.4);}
    c=s;
  }
  return anTone(c);
}
@style {"id":"an-wave","label":"Pop-Out Wave","desc":"The screen becomes a giant glass tank of sea: on every phrase a wave builds deep inside, rushes forward and crashes against the glass in white foam.","events":[6,15,19,14],"weight":"heavy","params":[["Water level",0.35],["Wave size",0.5],["Every",1,{"ints":[1,8]}],["Water colour",0.53],["Screen",0,{"steps":["Outside corner","Inside corner","Flat wall"]}],["Corner at",0.5],["Viewer distance",0.35],["Viewer height",0.4]]}
float AN_ph,AN_amp,AN_lvl;
float anWH(vec3 p,bool fine){
  float bd=-anScreenSD(p);
  float t=tmod(1.,TAU*60.);
  float h=AN_lvl+.025*sin(bd*9.-t*1.6)+.018*sin(dot(p.xz,vec2(.8,.5))*13.+t*1.2);
  float c=mix(AN_md*1.1,-.05,smoothstep(.0,.55,AN_ph));
  float grow=smoothstep(0.,.25,AN_ph)*(1.-smoothstep(.55,.85,AN_ph));
  h+=AN_amp*grow*exp(-pow((bd-c)/.22,2.))*(1.+.35*smoothstep(.15,0.,bd));
  h+=AN_amp*.35*smoothstep(.5,.62,AN_ph)*(1.-smoothstep(.62,.9,AN_ph))*exp(-bd/.08);
  if(fine)h+=(fbm(p.xz*7.+vec2(t*.15,-t*.1))-.5)*.03;else h+=(vnoise(p.xz*7.+vec2(t*.15,-t*.1))-.5)*.025;
  return h;
}
vec3 fx(vec2 uv){
  anSetup(uv,opt(uP4,3),uP5,uP6,uP7,.5);
  vec3 wc=hsv(uP3,.85,.55);vec3 deep=hsv(uP3+.03,.9,.12);
  float per=4.*irange(uP2,1.,8.);
  AN_ph=fract(uBeats/per);AN_amp=mix(.1,.42,uP1);AN_lvl=-.5+mix(.15,.75,uP0);
  vec3 hp,nrm;float tr;
  vec3 c=anRoom(AN_E,AN_rd,5.,hsv(uP3,.4,.7),hp,nrm,tr);
  float hP=anWH(AN_P,true);
  if(AN_P.y<hP){
    float dd=hP-AN_P.y;
    vec3 under=mix(wc*.9,deep,smoothstep(0.,.6,dd));
    float ca=fbm(AN_P.xz*5.+vec2(AN_P.y*3.,tmod(.4,200.)));
    under+=wc*pow(max(ca-.45,0.)*2.,2.)*.6*exp(-dd*3.);
    float foam=exp(-dd/.012)*1.2+exp(-dd/.05)*.25;
    float burst=smoothstep(.5,.62,AN_ph)*(1.-smoothstep(.62,.95,AN_ph));
    foam*=1.+burst*2.*fbm(AN_P.xy*18.+uTime);
    vec2 bg=AN_P.xy*vec2(60.,60.)+vec2(0.,uTime*2.);vec2 bid=floor(bg);
    float bub=step(.93,h21(bid))*smoothstep(.35,.1,length(fract(bg)-.5))*burst*exp(-dd*4.);
    c=under+vec3(.95,.98,1.)*(foam+bub*.6);
  }else{
    float burst=smoothstep(.48,.6,AN_ph)*(1.-smoothstep(.6,.9,AN_ph));
    float above=AN_P.y-hP;
    float mist=fbm(AN_P.xy*vec2(9.,5.)+vec2(0.,-uTime*1.5))*exp(-above/.09)*burst;
    c+=vec3(.85,.92,1.)*smoothstep(.25,.75,mist)*1.2;
    float t=AN_tS;float tp=t;bool hit=false;float f0=AN_P.y-hP;
    float mn=(tr-AN_tS)/40.;
    for(int i=0;i<24;i++){
      t+=max(f0*.7,mn);if(t>tr)break;
      vec3 p=AN_E+AN_rd*t;float f=p.y-anWH(p,false);
      if(f<0.){hit=true;break;}
      tp=t;f0=f;
    }
    if(hit){float a=tp,b=t;for(int j=0;j<6;j++){float m=.5*(a+b);vec3 pm=AN_E+AN_rd*m;if(pm.y-anWH(pm,false)<0.)b=m;else a=m;}t=b;}
    if(hit){
      vec3 p=AN_E+AN_rd*t;float e=.004;
      float h0=anWH(p,true);
      vec3 n=normalize(vec3(h0-anWH(p+vec3(e,0.,0.),true),e,h0-anWH(p+vec3(0.,0.,e),true)));
      float fr=.04+.96*anFres(n,AN_rd);
      vec3 r=reflect(AN_rd,n);
      vec3 sky=mix(hsv(uP3,.5,.08),hsv(uP3-.04,.45,.45),smoothstep(-.1,.7,r.y));
      vec3 body=mix(wc,deep,.55)*(.4+.6*max(dot(n,AN_L),0.));
      float crest=smoothstep(.05,.25,h0-AN_lvl);
      vec3 s=mix(body,sky,fr)+vec3(1.)*pow(max(dot(r,AN_L),0.),60.)*1.5;
      s+=wc*crest*.35;
      float surge=smoothstep(.12,.3,h0-AN_lvl);float fm=smoothstep(.5,.75,fbm(p.xz*14.+uTime*.3))*surge*1.5+smoothstep(.08,.0,-anScreenSD(p))*.3*surge;
      s=mix(s,vec3(.95,.97,1.),clamp(fm,0.,1.));
      c=s*exp(-max(t-AN_tS,0.)*.35);
    }
  }
  return anTone(c);
}
@style {"id":"an-infinity","label":"Infinity Room","desc":"A mirrored room full of hanging points of light behind the screen, reflected again and again into an endless glowing space that twinkles on the beat.","events":[19,4,17,15,7],"weight":"heavy","params":[["Light size",0.45],["Spacing",0.5],["Twinkle",0.5],["Palette",0,{"steps":["Many colours","Warm white","Ice blue"]}],["Screen",0,{"steps":["Outside corner","Inside corner","Flat wall"]}],["Corner at",0.5],["Viewer distance",0.35],["Viewer height",0.4]]}
vec3 fx(vec2 uv){
  anSetup(uv,opt(uP4,3),uP5,uP6,uP7,.3);
  vec3 o=vec3(dot(AN_P,AN_e1),AN_P.y,dot(AN_P,AN_e2));
  vec3 d=vec3(dot(AN_rd,AN_e1),AN_rd.y,dot(AN_rd,AN_e2));
  vec3 sz=AN_hi-AN_lo;
  float sp=mix(.12,.32,uP1);
  vec3 nc=max(floor(sz/sp+.5),vec3(1.));vec3 cs=sz/nc;
  float rad=mix(.003,.012,uP0);
  int pm=opt(uP3,3);
  vec3 acc=vec3(0.);
  float dt=min(min(cs.x,cs.y),cs.z)*.6;
  float t=dt*h21(uv*uRes)*.5;
  for(int i=0;i<24;i++){
    vec3 q=o+d*t;
    vec3 rq=q-AN_lo;
    vec3 k=floor(rq/sz);
    vec3 m=mod(rq,2.*sz);vec3 fq=mix(m,2.*sz-m,step(sz,m));
    vec3 sg=mix(vec3(1.),vec3(-1.),step(sz,m));
    vec3 fd=d*sg;
    vec3 ci=floor(fq/cs);
    vec3 j=h22(ci.xz+ci.y*7.13).xyx*vec3(1.,1.,0.)+vec3(0.,0.,h21(ci.xz*1.7+ci.y*3.1));
    vec3 lp=(ci+.25+.5*j)*cs;lp.y=(ci.y+.3+.4*h21(ci.xz+11.+ci.y))*cs.y;
    vec3 w=lp-fq;float tc=dot(w,fd);
    if(abs(tc)<dt*.5+.0001&&h21(ci.xz*5.3+ci.y*2.9+.7)<.4){
      float dd=length(w-fd*tc);
      float ref=pow(.82,abs(k.x)+abs(k.y)+abs(k.z));
      float hh=h21(ci.xz*3.1+ci.y*5.7);
      vec3 lc=pm==0?hsv(hh,.55,1.):pm==1?mix(vec3(1.,.78,.5),vec3(1.,.92,.8),hh):mix(vec3(.55,.8,1.),vec3(.85,.95,1.),hh);
      float tw=1.+uP2*(.7*sin(uTime*(2.+hh*4.)+hh*30.)+kick()*step(.6,hh)*1.5);
      float g=rad*rad/(dd*dd+rad*rad)+exp(-dd/(rad*5.))*.05;
      acc+=lc*g*ref*max(tw,.15)*exp(-t*.3);
    }
    t+=dt;
  }
  vec3 hp,nrm;float tr;
  vec3 room=anRoom(AN_E,AN_rd,.001,vec3(.5,.55,.7),hp,nrm,tr);
  return anTone(acc*2.2+room*.6);
}
@style {"id":"an-window","label":"Window Into Depth","desc":"The wall becomes a window onto a deep layered landscape (dunes, mountains or a night city) whose layers slide past each other in real parallax.","events":[6,14,19,15,7],"weight":"medium","params":[["Scene",0,{"steps":["Dunes","Mountains","Night city"]}],["Drift",0.35],["Sun glow",0.6],["Colour",0.07],["Screen",0,{"steps":["Outside corner","Inside corner","Flat wall"]}],["Corner at",0.5],["Viewer distance",0.35],["Viewer height",0.4]]}
float anRidge(float x,float k,int sc){
  if(sc==0)return -.32+k*.065+.06*sin(x*(2.6-k*.25)+k*1.7)+.035*sin(x*5.3+k*4.1)+.02*(vnoise(vec2(x*3.,k))-.5);
  if(sc==1)return -.3+k*.07+.2*(fbm(vec2(x*(1.3-k*.1)+k*3.7,k*1.3))-.5)*(1.+k*.15);
  float b=floor(x*(9.-k));float hb=h11(b*1.37+k*17.);return -.38+k*.06+.05+hb*.2*(1.-k*.08);
}
vec3 fx(vec2 uv){
  anSetup(uv,opt(uP4,3),uP5,uP6,uP7,.85);
  int sc=opt(uP0,3);
  vec3 tint=hsv(uP3,.6,1.);
  vec3 skyTop=sc==2?vec3(.01,.015,.05):mix(vec3(.1,.14,.32),tint*.5,.25);
  vec3 skyHor=sc==2?vec3(.12,.06,.18):mix(tint,vec3(1.,.8,.6),.4);
  float yv=AN_rd.y;
  vec3 sun=normalize(vec3(.18,.13,-1.));
  float sd=max(dot(AN_rd,sun),0.);
  vec3 col=mix(skyHor,skyTop,smoothstep(-.06,.6,yv));
  vec3 sunc=sc==2?vec3(.75,.82,1.):mix(tint,vec3(1.,.9,.7),.5);
  col+=sunc*(pow(sd,400.)*3.+(sc==2?pow(sd,90.)*.25+pow(sd,12.)*.04:pow(sd,30.)*.35+pow(sd,6.)*.12))*uP2;
  if(sc==2)col+=vec3(.6,.7,1.)*step(.997,h21(floor(AN_rd.xy*400.)))*smoothstep(0.,.3,yv);
  float drift=tmod(mix(0.,.08,uP1),400.);
  float cov=0.;vec3 acc=vec3(0.);
  for(int i=0;i<6;i++){
    float k=float(i);
    float zk=-.08-k*.32;
    if(AN_rd.z>-1e-4)break;
    float t=(zk-AN_E.z)/AN_rd.z;
    if(t<=0.)continue;
    vec3 p=AN_E+AN_rd*t;
    float x=p.x+drift*(1.+k*.2)+k*3.3;
    float rid=anRidge(x,k,sc);
    float w=1.5*t/max(AN_tS,.1)/uRes.y;
    float a=smoothstep(w,-w,p.y-rid);
    float fog=1.-exp(-(k+.5)*.42);
    vec3 lc=sc==2?vec3(.015,.012,.03):mix(tint*.12,tint*.55,1.-k/6.)*(.5+.5*smoothstep(rid-.25,rid,p.y));
    if(sc==1)lc=mix(vec3(.02,.03,.06),vec3(.12,.14,.22),1.-k/6.)*(.6+.4*smoothstep(rid-.3,rid,p.y));
    if(sc==2){float b=floor(x*(9.-k));vec2 wg=vec2(fract(x*(9.-k))*6.,p.y*60.);
      float win=step(.5,h21(floor(wg)+b*3.+k*19.+floor(uTime*.1)))*step(.25,fract(wg.x))*step(.3,fract(wg.y))*step(p.y,rid-.01);
      lc+=mix(vec3(1.,.75,.4),tint,.3)*win*.6*(1.-k/7.);}
    lc=mix(lc,skyHor*.85,fog*.75);
    lc+=mix(tint,vec3(1.,.9,.7),.5)*exp(-max(rid-p.y,0.)/.004)*a*.35*(1.-k/6.)*uP2;
    acc+=(1.-cov)*a*lc;cov+=(1.-cov)*a;
    if(cov>.995)break;
  }
  col=acc+(1.-cov)*col;
  return anTone(col*1.1);
}
@style {"id":"an-pillars","label":"Rising Pillars","desc":"A field of square pillars rises and falls in waves behind the screen, the front rows pushing out toward you, tops glowing and kicking up on the beat.","events":[6,14,15,19,3],"weight":"heavy","params":[["Pillar size",0.5],["Wave speed",0.4],["Height",0.4],["Colour",0.6],["Screen",0,{"steps":["Outside corner","Inside corner","Flat wall"]}],["Corner at",0.5],["Viewer distance",0.35],["Viewer height",0.4]]}
float AN_c,AN_hm,AN_ws;
float anPH(vec2 id){
  vec2 c=(id+.5)*AN_c;
  float t=tmod(AN_ws,TAU*100.);
  float h=.5+.5*sin(length(c)*7.-t*2.)*cos(c.x*3.1+t*.7);
  float b=step(.75,h21(id+bindex(1.)*.37))*kick();
  return mix(.04,AN_hm,clamp(h*.85+b*.3,0.,1.));
}
// is there a pillar in cell id (inside the cavity or in the strip just in front of the screen)?
float anPOn(vec2 id){
  vec3 cc=vec3((id.x+.5)*AN_c,0.,(id.y+.5)*AN_c);
  float sd=anScreenSD(cc);
  float ins=step(-AN_md+AN_c*.5,sd)*step(sd,.22);
  vec3 lc=vec3(dot(cc,AN_e1),0.,dot(cc,AN_e2));
  float ex=AN_mode==1?0.:.25;
  return ins*step(AN_lo.x+AN_c*.5,lc.x)*step(lc.x,AN_hi.x+(AN_mode==0?ex:0.))*step(AN_lo.z+AN_c*.5,lc.z)*step(lc.z,AN_hi.z+ex);
}
vec3 fx(vec2 uv){
  anSetup(uv,opt(uP4,3),uP5,uP6,uP7,.6);
  vec3 col=hsv(uP3,.7,1.);
  AN_c=mix(.07,.16,uP0);AN_hm=mix(.15,.85,uP2);AN_ws=mix(.1,1.,uP1);
  vec3 hp,nrm;float tr;
  vec3 c=anRoom(AN_E,AN_rd,1./AN_c,col*.35,hp,nrm,tr);
  float t0=max(AN_tS-.4,0.);vec3 ro=AN_E+AN_rd*t0;
  vec2 d=AN_rd.xz;d=mix(d,vec2(1e-5),step(abs(d),vec2(1e-5)));
  vec2 id=floor(ro.xz/AN_c);vec2 sg=sign(d);vec2 td=abs(AN_c/d);
  vec2 nx=((id+max(sg,0.))*AN_c-ro.xz)/d;
  float hw=AN_c*.42;bool hit=false;float th=0.;float top=0.;vec3 hn=vec3(0.);vec2 hid=id;
  for(int i=0;i<24;i++){
    if(anPOn(id)>.5){
      float h=anPH(id);float tp=-.5+h;
      vec3 bc=vec3((id.x+.5)*AN_c,-.5+h*.5,(id.y+.5)*AN_c);vec3 bs=vec3(hw,h*.5,hw);
      vec3 o=ro-bc;vec3 rr=mix(AN_rd,vec3(1e-6),step(abs(AN_rd),vec3(1e-6)));
      vec3 t1=(-bs-o)/rr,t2=(bs-o)/rr;vec3 tn=min(t1,t2),tf=max(t1,t2);
      float tN=max(max(tn.x,tn.y),tn.z),tF=min(min(tf.x,tf.y),tf.z);
      if(tN<tF&&tF>0.){hit=true;th=max(tN,0.);top=tp;hid=id;
        hn=tn.y>=tn.x&&tn.y>=tn.z?vec3(0.,1.,0.):tn.x>=tn.z?vec3(-sign(rr.x),0.,0.):vec3(0.,0.,-sign(rr.z));break;}
    }
    float tc=min(nx.x,nx.y);
    if(t0+tc>tr)break;
    if(nx.x<nx.y){id.x+=sg.x;nx.x+=td.x;}else{id.y+=sg.y;nx.y+=td.y;}
  }
  float t=t0+th;
  if(hit&&t<tr){
    vec3 p=AN_E+AN_rd*t;
    vec2 q=p.xz-(hid+.5)*AN_c;
    float onTop=step(.5,hn.y);
    float hnn=(top+.5)/max(AN_hm,.01);
    vec3 pc=hsv(uP3+hnn*.12,.7,1.);
    float dif=max(dot(hn,AN_L),0.)*.7+.3;
    float hgt=clamp((p.y+.5)/max(top+.5,.01),0.,1.);
    vec3 s=pc*(.08+.38*dif*hgt);
    float edge;
    if(onTop>.5){float ex=hw-max(abs(q.x),abs(q.y));edge=exp(-max(ex,0.)/.003);}
    else{float side=abs(hn.x)>.5?abs(q.y):abs(q.x);float ex=hw-side;float ey=top-p.y;edge=exp(-max(ex,0.)/.0025)*hgt*.7+exp(-max(ey,0.)/.004);}
    s+=pc*edge*.9;
    if(onTop>.5)s+=pc*(.55+.8*hnn);
    s*=exp(-max(t-AN_tS,0.)*.45);
    c=s;
  }
  return anTone(c*1.15);
}
@style {"id":"an-balls","label":"Ball Bounce Box","desc":"Glossy balls bounce around inside the corner on the beat, casting soft shadows and smacking into the glass right in front of you.","events":[6,15,17,14,9],"weight":"medium","params":[["Balls",2,{"ints":[1,5]}],["Size",0.5],["Bounce",0,{"steps":["Every beat","Every 2 beats","Every bar"]}],["Colour",0.0],["Screen",0,{"steps":["Outside corner","Inside corner","Flat wall"]}],["Corner at",0.5],["Viewer distance",0.35],["Viewer height",0.4]]}
vec4 anBall(int i,float n,float rad,float per){
  float fi=float(i);
  vec3 sz=AN_hi-AN_lo;
  float ext=AN_mode==1?0.:.2;
  float r=rad*mix(.75,1.15,h11(fi*3.7));
  float bt=uBeats/per+fi*.37;float f=fract(bt);
  float hy=mix(.45,.85,h11(fi*5.1))*(sz.y-2.*r);
  float y=AN_lo.y+r+hy*4.*f*(1.-f);
  float tx=tmod(mix(.05,.12,h11(fi*1.3)),1.)+h11(fi*9.1);
  float tz=tmod(mix(.04,.1,h11(fi*2.9)),1.)+h11(fi*4.4);
  float lx=AN_lo.x+r+(sz.x+ext-2.*r)*abs(fract(tx)*2.-1.);
  float lz=AN_lo.z+r+(sz.z+ext-2.*r)*abs(fract(tz)*2.-1.);
  vec3 w=AN_e1*lx+vec3(0.,y,0.)+AN_e2*lz;
  return vec4(w,r);
}
vec3 fx(vec2 uv){
  anSetup(uv,opt(uP4,3),uP5,uP6,uP7,.3);
  float n=irange(uP0,1.,5.);int bo=opt(uP2,3);float per=bo==0?1.:bo==1?2.:4.;
  float rad=mix(.05,.14,uP1);
  vec3 hp,nrm;float tr;
  vec3 c=anRoom(AN_E,AN_rd,5.,vec3(.55,.6,.75),hp,nrm,tr);
  float tb=1e9;vec4 bb=vec4(0.);float bi=0.;
  float occ=1.;
  for(int i=0;i<5;i++){
    if(float(i)>=n)break;
    vec4 b=anBall(i,n,rad,per);
    vec3 oc=AN_E-b.xyz;float pb=dot(oc,AN_rd);float qc=dot(oc,oc)-b.w*b.w;float h=pb*pb-qc;
    if(h>0.){float t=-pb-sqrt(h);if(t>0.&&t<tb){tb=t;bb=b;bi=float(i);}}
    vec3 dv=b.xyz-hp;float l=length(dv);
    occ*=1.-clamp(dot(nrm,dv/l),0.,1.)*b.w*b.w/(l*l)*1.4;
    vec3 sh=hp+AN_L*dot(b.xyz-hp,AN_L);float ds=length(sh-b.xyz);
    occ*=mix(1.,smoothstep(b.w*.6,b.w*1.6,ds),step(0.,dot(b.xyz-hp,AN_L))*.6);
  }
  c*=clamp(occ,.15,1.);
  if(tb<tr+.5){
    vec3 p=AN_E+AN_rd*tb;vec3 nn=normalize(p-bb.xyz);
    vec3 bc=uP3<.01?hsv(bi*.23+.95,.8,1.):hsv(uP3+bi*.05,.78,1.);
    float dif=max(dot(nn,AN_L),0.);
    vec3 r=reflect(AN_rd,nn);float fr=.05+.95*anFres(nn,AN_rd);
    vec3 h2,n2;float t2;vec3 rr=anRoom(p,r,5.,vec3(.55,.6,.75),h2,n2,t2);
    vec3 s=bc*(.12+.8*dif)+(rr*1.5+anEnv(r,bc)*.6)*fr+vec3(1.)*pow(max(dot(r,AN_L),0.),90.)*2.;
    s*=.6+.4*smoothstep(-.6,.2,nn.y);
    c=s;
  }
  return anTone(c*1.1);
}
@style {"id":"an-break","label":"Wall Breakthrough","desc":"The screen looks like the building's own wall; light leaks through the cracks, then it bursts open and the blocks fly out at you before the wall rebuilds itself.","events":[6,15,14,9,18],"weight":"heavy","params":[["Cycle",6,{"ints":[2,16]}],["Hole size",0.75],["Wall",0,{"steps":["Brick","Concrete blocks","White panels"]}],["Glow colour",0.08],["Screen",0,{"steps":["Outside corner","Inside corner","Flat wall"]}],["Corner at",0.5],["Viewer distance",0.35],["Viewer height",0.4]]}
float AN_bw,AN_bh,AN_R,AN_tau,AN_reb,AN_pre,AN_i0,AN_j0;vec2 AN_imp;float AN_cyc;
// brick (i,j) centre in picture units (x across 0..width, y -.5..5)
vec2 anBrickC(float i,float j){float off=mod(j,2.)*.5*AN_bw;return vec2((i+.5)*AN_bw-off,(j+.5)*AN_bh-.5);}
// a brick is knocked out when it is near the impact (ragged edge) and inside the 6 x 4 window of bricks that can fly
float anInHole(float i,float j){vec2 c=anBrickC(i,j);vec2 d=(c-AN_imp)*vec2(1.,1.25);
  float di=i-AN_i0,dj=j-AN_j0;float win=step(-3.,di)*step(di,2.)*step(-2.,dj)*step(dj,1.);
  return win*step(length(d),AN_R*mix(.7,1.25,h21(vec2(i,j)+AN_cyc*1.7)));}
vec3 anWallCol(int wm,vec2 f,vec2 id){
  float hh=h21(id*1.37);
  if(wm==0)return mix(vec3(.30,.11,.06),vec3(.45,.2,.11),hh)*(.85+.3*vnoise(f*vec2(20.,10.)+id));
  if(wm==1)return vec3(.34,.33,.31)*(.8+.25*hh)*(.85+.3*vnoise(f*vec2(30.,15.)+id*3.));
  return vec3(.82,.83,.85)*(.92+.08*hh);
}
vec3 fx(vec2 uv){
  anSetup(uv,opt(uP4,3),uP5,uP6,uP7,.4);
  vec2 A=aspect();int wm=opt(uP2,3);
  vec3 gc=hsv(uP3,.75,1.);
  AN_bw=wm==2?.3:.2;AN_bh=wm==2?.2:.095;
  float L=4.*irange(uP0,2.,16.);
  float ph=fract(uBeats/L);AN_cyc=floor(uBeats/L);
  float pb=.14;
  AN_imp=vec2(AN_xf+(h11(AN_cyc*1.3)-.5)*.25,(h11(AN_cyc*2.7)-.5)*.15);
  AN_R=mix(.12,.34,uP1);
  AN_j0=floor((AN_imp.y+.5)/AN_bh);AN_i0=floor((AN_imp.x+mod(AN_j0,2.)*.5*AN_bw)/AN_bw);
  AN_tau=(ph-pb)*L*secPerBeat();
  AN_pre=smoothstep(0.,pb,ph)*step(ph,pb);
  AN_reb=smoothstep(.86,.97,ph);
  float broken=step(pb,ph)*(1.-AN_reb);
  // the wall on the screen surface
  vec2 sp=vec2(uv.x*A.x,uv.y-.5);
  float j=floor((sp.y+.5)/AN_bh);float off=mod(j,2.)*.5*AN_bw;float i=floor((sp.x+off)/AN_bw);
  vec2 f=vec2(fract((sp.x+off)/AN_bw),fract((sp.y+.5)/AN_bh));
  vec2 fe=min(f,1.-f)*vec2(AN_bw,AN_bh);float me=min(fe.x,fe.y);
  float mort=wm==2?.004:.006;
  float px=1.5/uRes.y;
  float isM=smoothstep(mort+px,mort,me);
  float hole=anInHole(i,j);
  vec3 wcol=anWallCol(wm,f,vec2(i,j));
  wcol*=.75+.25*smoothstep(0.,.02,me);
  vec3 mc=wm==2?vec3(.25):vec3(.16,.15,.14);
  vec3 wall=mix(wcol,mc,isM);
  wall*=.55+.45*max(dot(AN_N,AN_L),0.)+.15;
  float hd=length((sp-AN_imp)*vec2(1.,1.25));
  wall+=gc*isM*hole*AN_pre*AN_pre*2.5*(.6+.4*sin(uTime*40.)*kick());
  wall+=gc*exp(-max(hd-AN_R,0.)/.06)*broken*.25;
  // behind: a blazing room
  vec3 hp,nrm;float tr;
  vec3 room=anRoom(AN_E,AN_rd,6.,gc,hp,nrm,tr);
  vec3 itw,inw;vec3 pw=anWallPt(AN_imp.x,AN_imp.y,itw,inw);vec3 cc=pw+normalize(pw-AN_E)*AN_md*.6;vec3 w=cc-AN_E;float tc=max(dot(w,AN_rd),0.);float dl=length(w-AN_rd*tc);
  room+=gc*(exp(-dl/.12)*1.4+exp(-dl/.4)*.45)+vec3(1.,.95,.9)*exp(-dl/.035)*1.2;
  float rays=pow(max(vnoise(vec2(atan(AN_rd.y-cc.y,AN_rd.x)*8.,uTime*.4))-.3,0.),2.)*2.;
  room+=gc*rays*exp(-dl/.3)*.5;
  float open=hole*broken*(1.-isM*0.);
  vec3 c=mix(wall,room,open);
  // flying bricks (a window of 5 x 7 around the impact)
  if(broken>.5&&AN_tau>0.){
    float best=AN_tS*1.0;vec3 bn=vec3(0.);vec2 bid=vec2(0.);vec3 bl=vec3(0.);
    for(int k=0;k<24;k++){
      float bi=AN_i0+float(k%6)-3.,bj=AN_j0+float(k/6)-2.;
      if(anInHole(bi,bj)<.5)continue;
      vec2 bc=anBrickC(bi,bj);
      vec3 tw,nw;vec3 P0=anWallPt(bc.x,bc.y,tw,nw);
      vec2 hh=h22(vec2(bi,bj)+AN_cyc*3.1);
      vec2 rd2=normalize(bc-AN_imp+1e-4);
      vec3 v=nw*mix(.45,1.1,hh.x)+(tw*rd2.x+vec3(0.,rd2.y,0.))*mix(.12,.45,hh.y)+vec3(0.,.25,0.);
      float T=AN_tau;
      vec3 C=P0+v*T+vec3(0.,-.55,0.)*T*T*.5-nw*.02;
      float a1=T*mix(-2.2,2.2,hh.y),a2=T*mix(-1.8,1.8,hh.x);
      vec3 ro=AN_E-C;
      vec3 o=vec3(dot(ro,tw),ro.y,dot(ro,nw)),d=vec3(dot(AN_rd,tw),AN_rd.y,dot(AN_rd,nw));
      o.xz=rot(-a1)*o.xz;d.xz=rot(-a1)*d.xz;o.yz=rot(-a2)*o.yz;d.yz=rot(-a2)*d.yz;
      vec3 bs=vec3(AN_bw*.47,AN_bh*.45,.03);
      d=mix(d,vec3(1e-6),step(abs(d),vec3(1e-6)));
      vec3 t1=(-bs-o)/d,t2=(bs-o)/d;vec3 tn=min(t1,t2),tf=max(t1,t2);
      float tN=max(max(tn.x,tn.y),tn.z),tF=min(min(tf.x,tf.y),tf.z);
      if(tN<tF&&tN>0.&&tN<best){
        best=tN;bid=vec2(bi,bj);
        vec3 ln=tn.x>tn.y&&tn.x>tn.z?vec3(-sign(d.x),0.,0.):tn.y>tn.z?vec3(0.,-sign(d.y),0.):vec3(0.,0.,-sign(d.z));
        vec3 lp=o+d*tN;bl=lp/bs;
        ln.yz=rot(a2)*ln.yz;ln.xz=rot(a1)*ln.xz;
        bn=tw*ln.x+vec3(0.,ln.y,0.)+nw*ln.z;
      }
    }
    if(best<AN_tS*.9999){
      vec3 bcol=anWallCol(wm,bl.xy*.5+.5,bid);
      float dif=max(dot(bn,AN_L),0.);
      vec3 s=bcol*(.5+.9*dif);
      vec3 p=AN_E+AN_rd*best;
      s+=gc*max(dot(bn,normalize(cc-p)),0.)*.6*exp(-AN_tau*.6);
      float eg=max(max(abs(bl.x),abs(bl.y)),abs(bl.z));
      s*=.75+.25*smoothstep(1.,.9,eg);
      c=s;
    }
  }
  return anTone(c*1.05);
}

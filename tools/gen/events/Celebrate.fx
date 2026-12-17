@family {"family":"Celebrate","fid":"IECB","name":"IM Celebrate","kind":"source","group":"Celebration","desc":"IMMINENCE: celebration moments on black: confetti cannons and rain, peony, willow and finale fireworks, balloons, sky lanterns, streamers, sparkler light painting, pyro waterfall, mirror-ball spots and foil number balloons. Locked to the beat."}
@common
// ---- Celebrate helpers (prefix cb) ----
// filmic roll-off, so stacked sparks bloom to white instead of clipping, with grain that only lives in the light
vec3 cbTone(vec3 c,float e){c=1.-exp(-max(c,0.)*e);return c*(1.+grainN(gl_FragCoord.xy/uRes)*.04);}
// colour sets: 0 Party, 1 Gold, 2 Silver, 3 Brand (hue control). h = random 0..1 per piece
vec3 cbPal(float h,int set,float hue){
  if(set==1)return gold(.35+.65*h);
  if(set==2)return mix(vec3(.62,.68,.80),vec3(1.,.98,.95),h);
  if(set==3)return h<.2?vec3(1.):hsv(hue+(h-.5)*.08,.85,1.);
  float k=floor(h*6.);
  return k<1.?vec3(1.,.18,.55):k<2.?vec3(1.,.78,.20):k<3.?vec3(.15,.85,1.):k<4.?vec3(.55,1.,.25):k<5.?vec3(.62,.32,1.):vec3(1.,.45,.12);
}
// 2D rotation
vec2 cbRot(vec2 p,float a){float c=cos(a),s=sin(a);return vec2(c*p.x-s*p.y,s*p.x+c*p.y);}
// one firework shell. q = pixel minus burst centre (picture units), age in seconds after the burst.
// N spokes, R = spread, g = gravity, life = seconds, trail = seconds of trail, crack = glitter at the end
vec3 cbShell(vec2 q,float age,float N,float R,float g,float life,float trail,float seed,vec3 c1,vec3 c2,float crack){
  if(age<0.||age>life)return vec3(0.);
  float k=2.6;
  vec2 qf=q;qf.y+=.5*g*age*age;                       // the whole burst falls together
  float sec=(atan(qf.y,qf.x)/TAU+.5)*N;float i0=floor(sec);
  float fade=1.-smoothstep(life*.45,life,age);
  float px=1./uRes.y;
  vec3 acc=vec3(0.);
  for(int j=-1;j<=1;j++){
    float id=mod(i0+float(j),N);
    float hh=h11(id*1.37+seed*17.1),hz=h11(id*7.31+seed*3.7);
    float ang=(id+.5+(hh-.5)*.7)/N*TAU-PI;
    float sp=R*sqrt(max(1.-pw2(hz*1.9-.95),.02));      // a 3D sphere seen flat: some stars come at you
    vec2 dir=vec2(cos(ang),sin(ang))*sp;
    float dmin=1e3,wmin=0.;vec2 a=vec2(0.);
    for(int s=0;s<=5;s++){
      float ts=max(age-trail*(1.-float(s)/5.),0.);
      vec2 b=dir*(1.-exp(-k*ts))/1.-vec2(0.,.5*g*ts*ts);
      if(s>0){float d=sdSeg(q,a,b);if(d<dmin){dmin=d;wmin=float(s)/5.;}}
      a=b;
    }
    float tw=crack>0.&&age>life*.45?step(.45,h11(floor(uTime*24.)+id*3.1+seed)):1.;
    float head=exp(-pw2(length(q-a)/(px*1.6+.0025)))*1.6*tw+exp(-length(q-a)/.012)*.25*tw;
    float tr=exp(-pw2(dmin/(px*1.2+.0012)))*pow(wmin,1.5)*.9;
    vec3 c=mix(c1,c2,smoothstep(.3,1.,age/life));
    acc+=c*(head+tr*(1.-.6*crack*tw))*(.7+.3*hh);
  }
  float ring=1.-exp(-k*age);
  acc+=c1*exp(-length(qf)/(R*.55*ring+.01))*.07*(1.-ring*.5);   // lit smoke and burst glow
  acc+=vec3(1.,.95,.85)*exp(-length(qf)/.03)*2.*exp(-age*14.);  // the bang
  return acc*fade;
}
// a rising shell before its burst: a spark with a short tail climbing from the bottom
vec3 cbRise(vec2 p,vec2 c,float u,vec3 col){
  if(u<0.||u>1.)return vec3(0.);
  float e=1.-pw2(1.-u);
  float y0=-.62;vec2 h=vec2(c.x+sin(u*9.)*.006,mix(y0,c.y,e));
  vec2 t=vec2(h.x,max(h.y-.09,y0));
  float d=sdSeg(p,t,h);float px=1./uRes.y;
  return col*(exp(-pw2(d/(px*1.2+.001)))*.6*smoothstep(t.y,h.y,p.y)+exp(-length(p-h)/.006)*1.2);
}
// a confetti piece: rotated rectangle that flips in 3D (width follows cos of the flip). returns coverage, shade
vec2 cbPiece(vec2 d,float sz,float ang,float flip,float shape){
  d=cbRot(d,ang);float f=cos(flip);
  vec2 b=shape<.5?vec2(sz*max(abs(f),.08),sz*.45):vec2(sz*.42*max(abs(f),.1),sz*.42);
  float sd=shape<.5?sdBox(d,b):length(d/vec2(max(abs(f),.1),1.))-sz*.42;
  float px=1.4/uRes.y;
  return vec2(smoothstep(px,-px,sd),.45+.55*abs(f)*(f>0.?1.:.75));
}
@style {"id":"cb-cannon","label":"Confetti Burst","desc":"Confetti cannons fire on the beat: a dense cloud blasts up, slows, then flutters down in the light.","events":[17,18,7,9,1,6,4],"weight":"medium","params":[["Fire every",2,{"ints":[1,16]}],["From",0,{"steps":["Both corners","Centre","Top"]}],["Amount",0.6],["Size",0.45],["Spread",0.55],["Colours",0,{"steps":["Party","Gold","Silver","Brand"]}],["Hue",0.6],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float every=irange(uP0,1.,16.);int from=opt(uP1,3);int set=opt(uP5,4);
  float spb=secPerBeat();
  vec3 col=vec3(0.);float cov=0.;
  for(int c=0;c<2;c++){
    if(from>0&&c>0)break;
    float side=from==0?(c==0?-1.:1.):0.;
    vec2 o=from==0?vec2(side*(A.x*.5-.05),-.58):from==1?vec2(0.,-.58):vec2(0.,.6);
    float up=from==2?-1.:1.;
    float b=uBeats/every+(from==0?float(c)*.0:0.);
    float idx=floor(b);float age=fract(b)*every*spb+.05;
    float k=2.4;float D=(1.-exp(-k*age))/k;
    float vt=.16;float fall=vt*(age-(1.-exp(-1.8*age))/1.8);
    // confetti cloud in launch-speed space: every piece keeps its own speed, the cloud as a whole slows and falls
    vec2 q=(p-o+vec2(0.,fall))/max(D,1e-3);
    float cs=.2;vec2 g=q/cs;vec2 gi=floor(g);
    float sz=mix(.007,.02,uP3);
    float baseAng=from==0?(side<0.?1.15:2.0):PI*.5*up;
    float spread=mix(.25,.75,uP4);
    for(int yy=-1;yy<=1;yy++)for(int xx=-1;xx<=1;xx++){
      vec2 ci=gi+vec2(xx,yy);
      vec2 hh=h22(ci+idx*13.1+float(c)*71.3);
      if(h21(ci*1.7+idx)>uP2*.9+.05)continue;
      vec2 v=(ci+.15+.7*hh)*cs;                       // this piece's launch speed
      float sp=length(v);float an=atan(v.y,v.x);
      float da=abs(mod(an-baseAng+PI,TAU)-PI);
      if(sp>3.4||sp<.3||da>spread)continue;
      float h3=h21(ci+5.3);
      float flut=sin(age*(3.+h3*4.)+h3*20.)*.02*smoothstep(.3,1.5,age);
      vec2 pos=o+v*D-vec2(0.,fall)+vec2(flut,0.);
      vec2 pc=cbPiece(p-pos,sz*(.7+.6*hh.x),h3*TAU+age*(2.+h3*6.),age*(5.+hh.y*9.)+h3*9.,step(.75,hh.y));
      float life=1.-smoothstep(max(every*spb-.35,.2),every*spb,age);
      float a=pc.x*life*(1.-cov);
      col+=cbPal(h21(ci+3.1),set,uP6)*pc.y*a;cov+=a;
    }
  }
  // muzzle flash of each shot
  float mf=flashEnv(every,9.,1.);
  vec2 o1=from==0?vec2(-(A.x*.5-.05),-.58):from==1?vec2(0.,-.58):vec2(0.,.6);
  col+=vec3(1.,.9,.7)*mf*(exp(-length(p-o1)/.05)+(from==0?exp(-length(p-vec2(A.x*.5-.05,-.58))/.05):0.))*.6;
  return cbTone(col,mix(.8,2.6,uP7));
}
@style {"id":"cb-rain","label":"Confetti Rain","desc":"Confetti falls from above in three depths, each piece spinning and flipping so it catches the light.","events":[17,18,7,4,9,1,13],"weight":"medium","params":[["Amount",0.6],["Fall speed",0.4],["Size",0.45],["Wind",0.5],["Depth blur",0.4],["Colours",0,{"steps":["Party","Gold","Silver","Brand"]}],["Hue",0.6],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int set=opt(uP5,4);
  vec3 col=vec3(0.);float cov=0.;
  float t=uTime*mix(.08,.45,uP1);
  for(int l=2;l>=0;l--){                                   // near first so it covers what is behind
    float fl=float(l);float z=1.-fl/2.;                    // 1 near .. 0 far
    float sc=mix(14.,5.,z)/mix(.6,1.5,uP2);
    vec2 q=p*sc+vec2((uP3-.5)*t*sc*1.2+fl*3.7,t*sc*(.6+.4*z)+fl*11.);
    vec2 gi=floor(q);vec2 hh=h22(gi+fl*29.);
    if(h21(gi*1.31+fl)>uP0*.85+.08)continue;
    float h3=h21(gi+7.7);
    vec2 c=gi+.5+(hh-.5)*.5+vec2(sin(uTime*(1.+h3*2.)+h3*30.)*.18,0.);
    float sz=.16;
    float blur=uP4*(1.-z)*.06+uP4*pw2(z)*.04;
    vec2 d=(q-c)/sc;
    vec2 pc=cbPiece(d,sz/sc*(1.+blur*20.),h3*TAU+uTime*(1.+h3*3.),uTime*(3.+hh.y*6.)+h3*9.,step(.7,hh.x));
    float a=pc.x*(.45+.55*z)*(1.-cov);
    col+=cbPal(h21(gi+3.3),set,uP6)*pc.y*a;cov+=a*.85;
  }
  return cbTone(col,mix(.8,2.6,uP7));
}
@style {"id":"cb-peony","label":"Fireworks Peony","desc":"Shells rise and burst into round peony flowers of stars with short trails and a soft smoke glow, one burst after another on the beat.","events":[18,13,9,17,2,1,7],"weight":"heavy","params":[["Burst every",1,{"ints":[1,8]}],["Shells",1,{"steps":["1","2","3"]}],["Size",0.55],["Stars",0.5],["Trails",0.4],["Colours",0,{"steps":["Party","Gold","Silver","Brand"]}],["Hue",0.05],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float every=irange(uP0,1.,8.);int ns=opt(uP1,3)+1;int set=opt(uP5,4);
  float spb=secPerBeat();vec3 col=vec3(0.);
  for(int i=0;i<3;i++){
    if(i>=ns)break;
    float b=uBeats/every+float(i)/float(ns)+float(i)*.13;
    float idx=floor(b);float tt=fract(b)*every*spb*float(ns);
    float rise=.55;
    vec2 h=h22(vec2(idx,float(i))*7.3);
    vec2 c=vec2((h.x-.5)*A.x*.7,.05+h.y*.3);
    vec3 c1=cbPal(h11(idx*3.1+float(i)),set,uP6),c2=set==0?cbPal(h11(idx*5.7+float(i)),set,uP6):c1*vec3(1.,.8,.6);
    col+=cbRise(p,c,tt/rise,c1*.8+.2);
    float R=mix(.18,.42,uP2)*(.8+.4*h.x);
    col+=cbShell(p-c,tt-rise,floor(mix(18.,40.,uP3)),R,.12,2.2,mix(.08,.4,uP4),idx+float(i)*9.,c1,c2,0.);
  }
  return cbTone(col,mix(.8,2.6,uP7));
}
@style {"id":"cb-willow","label":"Fireworks Willow","desc":"Golden willow shells: long glittering trails that hang and droop like branches before they fade, slow and grand.","events":[18,4,7,13,12,16],"weight":"heavy","params":[["Burst every",3,{"ints":[1,16]}],["Shells",0,{"steps":["1","2"]}],["Size",0.6],["Droop",0.55],["Glitter",1,"toggle"],["Colours",1,{"steps":["Party","Gold","Silver","Brand"]}],["Hue",0.6],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float every=irange(uP0,1.,16.);int ns=opt(uP1,2)+1;int set=opt(uP5,4);
  float spb=secPerBeat();vec3 col=vec3(0.);
  for(int i=0;i<2;i++){
    if(i>=ns)break;
    float b=uBeats/every+float(i)*.5;
    float idx=floor(b);float tt=fract(b)*every*spb;
    float rise=.7;
    vec2 h=h22(vec2(idx,float(i))*5.9+1.);
    vec2 c=vec2((h.x-.5)*A.x*.55+(ns>1?(float(i)-.5)*.5:0.),.2+h.y*.15);
    vec3 c1=cbPal(.55+.4*h.y,set,uP6),c2=set==1||set==0?vec3(1.,.55,.18):c1*.7;
    if(set==0)c1=gold(.8);
    col+=cbRise(p,c,tt/rise,vec3(1.,.8,.5));
    float life=min(4.5,every*spb-rise);
    col+=cbShell(p-c,tt-rise,30.,mix(.2,.45,uP2),mix(.12,.5,uP3),life,life*.55,idx*3.+float(i),c1,c2,uP4)*.9;
  }
  return cbTone(col,mix(.8,2.6,uP7));
}
@style {"id":"cb-finale","label":"Fireworks Finale","desc":"The big finish: four shells at a time across the sky, every beat, mixed peonies and crackling glitter over a glowing smoke haze.","events":[18,13,9,2,1,17],"weight":"heavy","params":[["Burst every",0,{"ints":[1,4]}],["Size",0.5],["Crackle",1,"toggle"],["Smoke glow",0.5],["Colours",0,{"steps":["Party","Gold","Silver","Brand"]}],["Hue",0.6],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float every=irange(uP0,1.,4.);int set=opt(uP4,4);
  float spb=secPerBeat();vec3 col=vec3(0.);vec3 smoke=vec3(0.);
  for(int i=0;i<4;i++){
    float b=uBeats/every+float(i)*.25;
    float idx=floor(b);float tt=fract(b)*every*spb*4.;
    vec2 h=h22(vec2(idx,float(i))*3.7+2.);
    vec2 c=vec2((float(i)-1.5)*A.x*.22+(h.x-.5)*.15,-.02+h.y*.32);
    vec3 c1=cbPal(h11(idx+float(i)*.37),set,uP5),c2=cbPal(h11(idx*1.9+float(i)),set,uP5);
    float cr=uP2>.5&&h.y>.5?1.:0.;
    col+=cbShell(p-c,tt,floor(mix(20.,30.,h.x)),mix(.14,.32,uP1)*(.8+.4*h.y),.15,min(2.,every*spb*4.),.18,idx*5.+float(i),c1,cr>0.?vec3(1.,.95,.8):c2,cr);
    smoke+=c1*exp(-length(p-c)/.35)*exp(-tt*.6);
  }
  float haze=fbmT(p*2.5,uTime*.5);
  col+=smoke*haze*uP3*.18;
  return cbTone(col,mix(.8,2.6,uP6));
}
@style {"id":"cb-balloons","label":"Balloons Rise","desc":"Glossy balloons float up in three depths, swaying on their strings, with soft studio highlights.","events":[17,4,6,15,9,18],"weight":"medium","params":[["Amount",0.55],["Rise speed",0.35],["Size",0.5],["Sway",0.5],["Finish",0,{"steps":["Glossy","Matte","Metallic"]}],["Colours",0,{"steps":["Party","Gold","Silver","Brand"]}],["Hue",0.6],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int set=opt(uP5,4);int fin=opt(uP4,3);
  vec3 col=vec3(0.);float cov=0.;
  float t=uTime*mix(.04,.25,uP1);
  for(int l=0;l<3;l++){                                   // near layer first
    float fl=float(l);float z=1.-fl/2.;
    float sc=mix(5.2,2.2,z)/mix(.7,1.35,uP2);
    vec2 q=p*sc-vec2(fl*2.3,t*sc*(.7+.3*z))+vec2(0.,fl*5.1);
    vec2 gi=floor(q);vec2 hh=h22(gi+fl*17.);
    if(h21(gi*1.9+fl*3.)>uP0*.8+.12)continue;
    float h3=h21(gi+4.4);
    float sw=sin(uTime*(.6+h3*.6)+h3*20.)*.12*uP3;
    vec2 c=gi+vec2(.5+(hh.x-.5)*.3+sw,.6);
    vec2 d=q-c;
    // string first (behind)
    float sx=c.x-sw*.4*(c.y-q.y)+sin((q.y-c.y)*9.+uTime*2.+h3*9.)*.025;
    float str=lineAA(q.x-sx,.006)*step(q.y,c.y-.27)*step(c.y-.6,q.y);
    vec2 e=d/vec2(.24,.28);float r=length(e);
    float body=smoothstep(1.+.012*sc,1.-.012*sc,r);
    float knot=fillAA(sdBox(d-vec2(0.,-.29),vec2(.03-(d.y+.29)*.4,.025))/sc);
    float a=max(body,knot);
    vec3 bc=cbPal(h21(gi+2.2),set,uP6);
    vec3 n=vec3(e,sqrt(max(1.-r*r,0.)));
    vec3 L=normalize(vec3(-.5,.6,.65));
    float dif=max(dot(n,L),0.);
    float spec=pow(max(dot(reflect(-L,n),vec3(0.,0.,1.)),0.),fin==1?6.:fin==2?14.:40.);
    vec3 shade=fin==2?bc*(.25+1.1*dif)+mix(bc,vec3(1.),.5)*spec*1.2:bc*(.3+.75*dif)+vec3(1.)*spec*(fin==1?.12:.9);
    shade+=bc*pow(1.-n.z,3.)*.35;                           // light through the thin edge
    vec3 sc3=mix(shade,bc*.6,1.-smoothstep(.0,.3,body))*(knot>body?.7:1.);
    float dim=.55+.45*z;
    float aa=a*(1.-cov);
    col+=sc3*dim*aa+vec3(.8)*str*dim*(1.-cov)*.35*(1.-a);cov+=aa;
  }
  return cbTone(col,mix(.8,2.4,uP7));
}
@style {"id":"cb-lanterns","label":"Sky Lanterns","desc":"Warm paper lanterns drift up into the night in deep perspective, each flame flickering softly inside.","events":[4,18,12,13,20,17,16],"weight":"medium","params":[["Amount",0.4],["Rise speed",0.3],["Size",0.5],["Glow",0.6],["Warmth",0.6],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=vec3(0.);
  float t=uTime*mix(.03,.18,uP1);
  vec3 warm=mix(vec3(1.,.72,.42),vec3(1.,.5,.15),uP4);
  for(int l=0;l<4;l++){
    float fl=float(l);float z=1.-fl/3.;
    float sc=mix(16.,3.,z)/mix(.7,1.4,uP2);
    vec2 q=p*sc-vec2(fl*1.7+sin(t*.5+fl)*.6,t*sc*(.5+.5*z))+vec2(0.,fl*3.);
    vec2 gi=floor(q);vec2 hh=h22(gi+fl*11.);
    if(h21(gi*2.3+fl)>(uP0*.7+.15)*(.35+.65*z))continue;
    float h3=h21(gi+9.1);
    vec2 c=gi+.5+(hh-.5)*.4+vec2(sin(uTime*(.3+h3*.4)+h3*30.)*.08,0.);
    vec2 d=q-c;
    float w=mix(.13,.17,(d.y+.2)/.4);                       // wider at the top
    float sd=sdRB(vec2(d.x*.17/w,d.y),vec2(.13,.2),.06);
    float body=fillAA(sd/sc*1.6);
    float fl1=.75+.25*vnoise(vec2(uTime*7.+h3*40.,h3*9.));
    float inner=exp(-length((d-vec2(0.,-.14))/vec2(1.,1.6))/.09)*1.6*fl1;
    float paper=.35+.65*smoothstep(.22,-.2,d.y);
    vec3 lc=warm*(body*paper*fl1*(.6+.4*smoothstep(.15,0.,abs(d.x)))+inner*body);
    lc+=warm*exp(-max(sd,0.)/.12)*uP3*.35*fl1;              // halo
    col+=lc*(.35+.65*z)*(1.-.4*(1.-z));
  }
  col+=warm*.03*smoothstep(.6,-.6,p.y);
  return cbTone(col,mix(.7,2.2,uP5));
}
@style {"id":"cb-streamers","label":"Streamers Fall","desc":"Curling ribbon streamers twist down through the frame, bright on the front face and darker on the back.","events":[17,18,9,2,20,7],"weight":"medium","params":[["Amount",0.55],["Fall speed",0.35],["Width",0.45],["Curl",0.5],["Colours",0,{"steps":["Party","Gold","Silver","Brand"]}],["Hue",0.6],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int set=opt(uP4,4);
  vec3 col=vec3(0.);float cov=0.;
  for(int l=0;l<3;l++){
    float fl=float(l);float z=1.-fl/2.;
    float cw=mix(.12,.3,z);
    float x=p.x/cw+fl*.37;float ci=floor(x);
    for(int j=-1;j<=1;j++){
      float id=ci+float(j);
      float h=h11(id*1.7+fl*13.),h2=h11(id*3.9+fl*5.);
      if(h2>uP0*.8+.15)continue;
      float speed=mix(.15,.6,uP1)*(.7+.6*h)*(.6+.4*z);
      float L=1.1+h*.8;float cyc=L+1.2;
      float top=.6-mod(uTime*speed+h*9.,cyc)+L;         // top end of the ribbon
      float yy=p.y;if(yy>top||yy<top-L)continue;
      float k=mix(4.,14.,uP3)/(.6+.6*z);
      float ph=yy*k+uTime*(1.5+h)+h*20.;
      float xc=(id+.5+(h-.5)*.4)*cw+sin(ph)*mix(.02,.07,uP3)*(.6+.6*z);
      float slope=cos(ph)*mix(.02,.07,uP3)*(.6+.6*z)*k;
      float tw=cos(yy*k*.55+uTime*2.+h*30.);
      float hw=mix(.004,.014,uP2)*(.4+.8*z)*max(abs(tw),.12);
      float d=abs(p.x-xc)/sqrt(1.+slope*slope)-hw;
      float a=fillAA(d)*smoothstep(top-L,top-L+.03,yy)*smoothstep(top,top-.03,yy)*(1.-cov);
      vec3 c=cbPal(h11(id*7.7+fl),set,uP5);
      float face=tw>0.?1.:.5;
      float sheen=pow(max(tw,0.),6.)*.6;
      col+=(c*face*(.55+.45*z)+vec3(sheen))*a;cov+=a;
    }
  }
  return cbTone(col,mix(.8,2.6,uP6));
}
@style {"id":"cb-sparkler","label":"Sparkler Writing","desc":"Sparklers draw glowing light-painting loops in the dark, with a fizzing spray of sparks at each tip.","events":[17,4,18,7,13],"weight":"medium","params":[["Sparklers",0,{"ints":[1,3]}],["Path",0,{"steps":["Figure eight","Heart","Circles","Waves"]}],["Speed",0.45],["Trail",0.6],["Spray",0.6],["Colour",0,{"steps":["Warm gold","White","Brand"]}],["Hue",0.6],["Brightness",0.6]]}
vec2 cbPath(float s,int m,float i){
  float t=s+i*2.1;
  if(m==0)return vec2(sin(t)*.42,sin(t*2.)*.18)+vec2(0.,(i-1.)*.12);
  if(m==1){float a=t;return vec2(.016*16.*pow(sin(a),3.),.016*(13.*cos(a)-5.*cos(2.*a)-2.*cos(3.*a)-cos(4.*a))+.03)*(1.-.15*i)+vec2((i-1.)*.25,0.);}
  if(m==2)return vec2(cos(t),sin(t))*(.18+.06*sin(t*.37))+vec2((i-1.)*.4,0.);
  return vec2(fract(t*.08)*1.6-.8,sin(t*1.7)*.2);
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int n=int(irange(uP0,1.,3.));int m=opt(uP1,4);int cs=opt(uP5,3);
  vec3 sc=cs==0?vec3(1.,.72,.35):cs==1?vec3(.9,.93,1.):hsv(uP6,.8,1.);
  float sp=mix(.4,2.2,uP2);float trail=mix(.6,4.,uP3);
  float px=1./uRes.y;vec3 col=vec3(0.);
  for(int i=0;i<3;i++){
    if(i>=n)break;
    float fi=float(i);float s=uTime*sp;
    float dmin=1e3,wmin=0.;vec2 a=cbPath(s,m,fi);vec2 head=a;
    for(int k=1;k<=16;k++){
      float u=float(k)/16.;
      vec2 b=cbPath(s-u*trail,m,fi);
      float d=sdSeg(p,a,b);if(d<dmin){dmin=d;wmin=1.-u;}
      a=b;
    }
    // long-exposure trail: hot core cooling to orange and fading out
    vec3 tc=mix(vec3(1.,.35,.08),sc,wmin);
    col+=tc*(exp(-pw2(dmin/(px*1.3+.0015)))*.9+exp(-dmin/.012)*.12)*pow(wmin,.8);
    // spark spray around the tip, redrawn 15 times a second (small and local, not a flash)
    vec2 q=p-head;float r=length(q);
    float N=26.;float an=atan(q.y,q.x);float sec=floor((an/TAU+.5)*N);
    float fr=floor(uTime*15.+fi*3.);
    for(int j=-1;j<=1;j++){
      float id=sec+float(j);
      float h=h11(id*1.3+fr*7.1+fi),h2=h11(id*5.1+fr*3.3);
      float ang=(id+.5+(h-.5))/N*TAU-PI;
      float len=mix(.02,.11,uP4)*h2*h2;
      vec2 e=vec2(cos(ang),sin(ang))*len;
      float d=sdSeg(q,vec2(0.),e);
      // a small fork near the end of some sparks
      if(h>.6){vec2 f=e+vec2(cos(ang+.7),sin(ang+.7))*len*.35;d=min(d,sdSeg(q,e*.75,f));}
      col+=mix(sc,vec3(1.),.5)*exp(-pw2(d/(px*1.1+.0006)))*(1.-r/(len+.02))*step(h2,.85)*1.2;
    }
    col+=vec3(1.,.95,.85)*exp(-r/.006)*1.8+sc*exp(-r/.05)*.25;
  }
  return cbTone(col,mix(.8,2.6,uP7));
}
@style {"id":"cb-waterfall","label":"Pyro Waterfall","desc":"A curtain of falling sparks pours from a line across the top, like a stage pyro waterfall, white-hot then cooling to gold.","events":[18,1,7,13,9,2,16],"weight":"medium","params":[["Density",0.45],["Fall speed",0.5],["Drop",0.75],["Beat swell",0.4],["Width",0.9],["Colour",0,{"steps":["Gold","Silver","Brand"]}],["Hue",0.6],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP5,3);
  float top=.47;float H=mix(.4,1.05,uP2);
  float fromTop=top-p.y;
  float W=A.x*.5*uP4;
  float edge=smoothstep(W+.02,W-.06,abs(p.x));
  vec3 hot=cs==1?vec3(.95,.97,1.):vec3(1.,.95,.8);
  vec3 cool=cs==0?vec3(1.,.55,.15):cs==1?vec3(.5,.6,.85):hsv(uP6,.85,1.);
  vec3 col=vec3(0.);float px=1./uRes.y;
  if(fromTop>-.02){
    float s=sqrt(max(fromTop,0.)/H);                     // time-like: sparks speed up as they fall
    float rate=mix(.4,1.4,uP1);
    for(int l=0;l<3;l++){
      float fl=float(l);
      float cw=mix(.016,.03,fl/2.);
      float xi=floor(p.x/cw);float xf=fract(p.x/cw)-.5;
      float h=h11(xi*1.7+fl*9.);
      if(h>uP0*.9+.05)continue;
      float M=6.+fl*2.;
      float y=s*M-uTime*rate*M*(.8+.4*h)+h*30.;
      float yi=floor(y);float yf=fract(y);
      float h2=h11(yi*3.1+xi*1.3+fl);
      float jx=(h2-.5)*.6+sin(s*9.+h*20.)*.1;
      float st=.1+s*.35;                                   // streak gets longer as it speeds up
      float dy=(yf-.5)/st;float dx=(xf-jx)*cw/(px*1.1+.0005);
      float spark=exp(-dx*dx-dy*dy*4.)*step(.25,h2);
      vec3 c=mix(hot,cool,smoothstep(.15,.9,s));
      col+=c*spark*(1.-smoothstep(.75,1.,s))*(.6+.4*fl/2.);
    }
    col+=hot*exp(-fromTop/.012)*.35*step(-.02,fromTop);   // the glowing line of emitters
    col+=cool*.05*exp(-fromTop/.3)*(1.-smoothstep(.8,1.,s));
  }
  col*=edge*(1.+uP3*uBeatAmt*kick()*.8);
  return cbTone(col,mix(.8,2.6,uP7));
}
@style {"id":"cb-disco","label":"Disco Ball Spots","desc":"A mirror ball turns and throws hundreds of little light spots sweeping across the room, with the ball itself hanging at the top.","events":[17,3,4,1,18,15],"weight":"medium","params":[["Spin speed",0.35],["Spots",0.55],["Spot size",0.4],["Show ball",1,"toggle"],["Colour",0,{"steps":["White","Party","Gold","Brand"]}],["Hue",0.6],["Twinkle",0.5],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP4,4);
  float rot=uTime*mix(.03,.25,uP0);
  // spots: a latitude-longitude grid on the ball, thrown flat onto the wall
  float rows=mix(10.,22.,uP1);
  vec2 bc=vec2(0.,.36);
  vec2 d=p-bc;
  float lat=atan(d.y,1.)*rows/1.2;
  float ly=floor(lat);float lf=fract(lat)-.5;
  float cl=cos(clamp(atan(d.y,1.),-1.4,1.4));
  float lon=(atan(d.x,1.)/TAU+rot)*rows*4.*cl;
  float lx=floor(lon);float lfx=fract(lon)-.5;
  float h=h21(vec2(lx,ly));
  vec2 jit=(h22(vec2(lx,ly)*1.3)-.5)*.35;
  float r=length(vec2(lfx,lf)-jit);
  float sz=mix(.08,.22,uP2);
  float sp=smoothstep(sz,sz*.55,r)*step(.25,h);
  float tw=1.-uP6*.7*step(.7,h11(floor(uTime*6.)+lx*1.3+ly*7.1));
  vec3 c=cs==0?vec3(1.):cs==1?cbPal(h,0,0.):cs==2?gold(.5+.5*h):(h<.3?vec3(1.):hsv(uP5,.8,1.));
  vec3 col=c*sp*tw*(.5+.5*h)*(1.-smoothstep(.2,.9,abs(d.y)-.0))*1.2;
  col+=c*sp*tw*.25*smoothstep(1.,.2,length(d));
  if(uP3>.5){
    float br=.09;float rb=length(d);
    if(rb<br+.02){
      vec2 e=d/br;float z=sqrt(max(1.-dot(e,e),0.));
      float fla=asin(clamp(e.y,-1.,1.))*9.;float flo=(atan(e.x,z)+rot*TAU)*9.;
      vec2 f=vec2(fract(flo),fract(fla));float edgeF=min(min(f.x,1.-f.x),min(f.y,1.-f.y));
      float fh=h21(floor(vec2(flo,fla)));
      vec3 ball=vec3(.35,.37,.42)*(.4+.6*z)+vec3(1.)*pow(fh,12.)*1.5*z;
      ball*=smoothstep(.0,.08,edgeF)*.8+.2;
      col=mix(col,ball,fillAA(rb-br));
      col+=vec3(1.)*exp(-length(d-vec2(-.03,.03))/.01)*.6;
    }
    col+=vec3(.6)*lineAA(d.x,.0015)*step(br,d.y);
  }
  return cbTone(col,mix(.8,2.6,uP7));
}
@style {"id":"cb-foil","label":"Foil Number Balloons","desc":"Big shiny foil number balloons (an age, an anniversary or a year) bob gently on their strings with moving reflections.","events":[17,4,18,7,6],"weight":"medium","params":[["Number",21,{"ints":[0,99]}],["Digits",1,{"steps":["1","2"]}],["Finish",0,{"steps":["Gold","Silver","Rose gold","Brand"]}],["Hue",0.6],["Size",0.6],["Bob",0.5],["Shine",0.6],["Brightness",0.6]]}
float cbFoilD(vec2 p,float v,int nd,float S){return sdNumber(p/S,v,nd,.07)*S;}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float v=irange(uP0,0.,99.);int nd=opt(uP1,2)+1;int fin=opt(uP2,4);
  float S=mix(.45,.85,uP4);
  float bob=sin(uTime*1.1)*.015*uP5*2.;float tilt=sin(uTime*.7)*.04*uP5;
  vec2 q=cbRot(p-vec2(0.,.05+bob),tilt);
  float th=.055*S;
  float d=cbFoilD(q,v,nd,S);
  vec3 col=vec3(0.);
  // string(s) under each digit
  for(int i=0;i<2;i++){
    if(i>=nd)break;
    float x=(float(i)-float(nd-1)*.5)*.62*S;
    float sx=x+sin((q.y+uTime)*6.+float(i))*.01;
    col+=vec3(.75)*lineAA(q.x-sx,.0012)*step(q.y,-.45*S)*.5;
  }
  if(d<.02){
    // pillow height from the distance: puffed in the middle of each stroke, a crease at the edge
    vec2 e=vec2(.0015,0.);
    float hgt=sqrt(clamp(-d/th,0.,1.));
    float hx=sqrt(clamp(-cbFoilD(q+e.xy,v,nd,S)/th,0.,1.))-hgt;
    float hy=sqrt(clamp(-cbFoilD(q+e.yx,v,nd,S)/th,0.,1.))-hgt;
    vec3 n=normalize(vec3(-hx/e.x*th*.6,-hy/e.x*th*.6,1.));
    // studio reflections: a soft box above and moving streaks
    vec3 rd=reflect(vec3(0.,0.,-1.),n);
    float env=.25+.75*smoothstep(-.2,.8,rd.y)+.9*exp(-pw2((rd.x+sin(uTime*.4)*.6)/.18))*uP6;
    env+=.6*exp(-pw2((rd.x-rd.y*.5-.5)/.06))*uP6;
    vec3 base=fin==0?vec3(1.,.74,.32):fin==1?vec3(.86,.88,.93):fin==2?vec3(1.,.62,.55):hsv(uP3,.75,1.);
    vec3 c=base*(.18+.9*env)+vec3(1.)*pow(max(rd.y,0.),20.)*.6*uP6;
    c*=.75+.25*n.z;
    col=mix(col,c,fillAA(d));
    col+=base*exp(-max(d,0.)/.01)*.15;
  }
  return cbTone(col,mix(.8,2.6,uP7));
}

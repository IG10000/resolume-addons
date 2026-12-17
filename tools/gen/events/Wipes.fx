@family {"family":"Wipes","fid":"IEWP","name":"IM Event Wipes","kind":"mixer","group":"Transitions","desc":"IMMINENCE: show-quality wipes between two clips for any event: light sweeps, gold shimmer, confetti, clock, heart and star irises, ink, burning paper, shards, blinds, liquid waves and a glowing dissolve."}
@common
// fades the decorations in and out so the first and last frames are exactly the two clips
float wpEdge(float pr){return smoothstep(0.,.06,pr)*smoothstep(1.,.94,pr);}
// position 0..1 along a wipe direction (0 = where it starts) and the coordinate across it
vec2 wpAxis(vec2 uv,int k){
  if(k==0)return vec2(uv.x,uv.y);
  if(k==1)return vec2(1.-uv.x,uv.y);
  if(k==2)return vec2(uv.y,uv.x);
  if(k==3)return vec2(1.-uv.y,uv.x);
  return vec2((uv.x+1.-uv.y)*.5,(uv.x+uv.y)*.5);
}
vec2 wpDirV(int k){return k==0?vec2(1.,0.):k==1?vec2(-1.,0.):k==2?vec2(0.,1.):k==3?vec2(0.,-1.):normalize(vec2(1.,-1.));}
float wpTri(vec2 p,vec2 a,vec2 b,vec2 c){
  float d=min(min(sdSeg(p,a,b),sdSeg(p,b,c)),sdSeg(p,c,a));
  float s=sign((b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x));
  float e0=s*((b.x-a.x)*(p.y-a.y)-(b.y-a.y)*(p.x-a.x));
  float e1=s*((c.x-b.x)*(p.y-b.y)-(c.y-b.y)*(p.x-b.x));
  float e2=s*((a.x-c.x)*(p.y-c.y)-(a.y-c.y)*(p.x-c.x));
  return (e0>=0.&&e1>=0.&&e2>=0.)?-d:d;
}
vec2 wpVert(vec2 id,float c){return (id+(h22(id+31.7)-.5)*.62)*c;}
@style {"id":"wp-sweep","label":"Light Sweep Wipe","desc":"A bright bar of light with an anamorphic streak sweeps across at an angle and leaves the new clip behind it.","events":[6,7,5,15,1,8],"weight":"light","params":[["Angle",0.35],["Width",0.4],["Glow",0.6],["Colour",0.1],["Tint",0.25]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float an=mix(-.9,.9,uP0);
  vec2 q=rot(an)*p;
  float ext=.5*(A.x*abs(cos(an))+abs(sin(an)));
  float W=mix(.02,.12,uP1);
  float e=ease3(pr);
  float F=mix(ext+W*3.,-ext-W*3.,e);
  float x=q.x-F;
  float m=smoothstep(-W*.6,W*.6,x);
  vec3 a=TA(uv).rgb,b=TB(uv).rgb;
  float fe=wpEdge(pr);
  float core=exp(-abs(x)/(W*.25))*1.1+exp(-abs(x)/W)*.45;
  float halo=exp(-abs(x)/(W*4.))*uP2;
  float streak=exp(-abs(x)/(W*.08))*(.6+.4*vnoise(vec2(q.y*40.,uTime)))*.7;
  vec3 lc=mix(vec3(1.,.98,.94),hsv(uP3,.6,1.),uP4);
  vec3 col=mix(a,b,m);
  col*=1.+halo*fe*.9;
  col+=lc*(core*uP2*1.3+streak+halo*.25)*fe;
  return col;
}
@style {"id":"wp-gold","label":"Gold Shimmer Wipe","desc":"A wavy band of twinkling gold glitter sweeps across, warming both pictures as it passes and leaving the new clip.","events":[4,7,17,8,18],"weight":"medium","params":[["Direction",0,{"steps":["Left to right","Right to left","Bottom up","Top down","Diagonal"]}],["Sparkle",0.6],["Band width",0.5],["Warmth",0.5]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();int dk=opt(uP0,5);
  vec2 ax=wpAxis(uv,dk);
  float bw=mix(.05,.22,uP2);
  float wav=(fbm(vec2(ax.y*3.,uTime*.4))-.5)*.12+sin(ax.y*9.+uTime*2.)*.01;
  float F=mix(-bw*1.5-.08,1.+bw*1.5+.08,pr);
  float x=F-ax.x-wav;          // > 0: already crossed by the band
  float m=smoothstep(-bw*.35,bw*.35,x);
  vec3 a=TA(uv).rgb,b=TB(uv).rgb;
  float fe=wpEdge(pr);
  float band=exp(-pow(abs(x/bw),2.));
  vec3 warm=mix(vec3(1.),vec3(1.25,1.,.65),uP3);
  vec3 col=mix(a,b,m)*mix(vec3(1.),warm,band*fe);
  col+=gold(.6)*band*fe*.35;
  // glitter: two layers of tiny twinkling flakes, dense inside the band
  vec2 p=(uv-.5)*A;
  for(int l=0;l<2;l++){
    float sc=l==0?110.:60.;
    vec2 g=p*sc+vec2(0.,float(l)*7.3);vec2 id=floor(g);vec2 f=fract(g)-.5;
    vec2 o=(h22(id+float(l)*13.)-.5)*.6;
    float hs=h21(id+float(l)*5.);
    float tw=pow(.5+.5*sin(uTime*mix(4.,10.,hs)+hs*40.),10.);
    float d=length(f-o);
    float px=sc*1.5/uRes.y;
    float dot_=smoothstep(.12+px,.0,d);
    vec2 fo=abs(f-o);
    float cross_=(exp(-fo.x*40.)*exp(-fo.y*4.)+exp(-fo.y*40.)*exp(-fo.x*4.))*step(.75,hs);
    float dens=band*step(hs,mix(.3,.85,uP1));
    col+=gold(.75+.25*hs)*(dot_*1.6+cross_*.8)*tw*dens*fe*(l==0?.8:1.2)*uP1*1.6;
  }
  return col;
}
@style {"id":"wp-confetti","label":"Confetti Wipe","desc":"A shower of tumbling paper confetti falls through the screen and the new clip is waiting behind it.","events":[17,4,7,9,18],"weight":"medium","params":[["Density",0.7],["Size",0.6],["Colours",0,{"steps":["Party","Gold and white","Silver and blue","Brand colours"]}],["Direction",0,{"steps":["Falling","Rising"]}],["Spin",0.5]]}
vec3 wpConfCol(int k,float h){
  if(k==0){int i=int(h*6.);return i==0?vec3(1.,.82,.3):i==1?vec3(1.,.42,.62):i==2?vec3(.35,.85,1.):i==3?vec3(.62,.45,1.):i==4?vec3(.98,.96,.9):vec3(.45,1.,.7);}
  if(k==1)return h<.6?gold(.5+h*.8):vec3(.97,.96,.92);
  if(k==2)return h<.55?vec3(.8,.83,.88)*(.9+h*.3):vec3(.3,.55,1.);
  return h<.5?uBrandA:uBrandB;
}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();bool up=opt(uP3,2)==1;
  float y=up?uv.y:1.-uv.y;
  float bw=.22;
  float F=mix(-bw*1.6,1.+bw*1.6,pr);
  vec2 p=(uv-.5)*A;
  float edge=y+(vnoise(vec2(p.x*6.,3.))-.5)*bw*.9;
  float m=smoothstep(F+.04,F-.04,edge);
  vec3 col=mix(TA(uv).rgb,TB(uv).rgb,m);
  float fe=wpEdge(pr);
  int ck=opt(uP2,4);
  float sz=mix(.03,.07,uP1);
  float fall=up?-1.:1.;
  for(int l=0;l<3;l++){
    float fl=float(l);float z=fl/2.;          // 0 far, 1 near
    float cell=sz*mix(.55,1.15,z);
    float sc=1./cell;
    float spd=mix(.12,.3,z);
    vec2 g=p*sc;
    g.y+=fall*uTime*spd*sc;
    g.x+=fl*.37;
    vec2 id=floor(g);vec2 f=fract(g)-.5;
    float hs=h21(id+fl*19.3);
    float py=(id.y+.5)/sc-fall*uTime*spd;
    float cy=up?py+.5:.5-py;
    float dens=exp(-pow(abs((cy-F+bw*.2)/(bw*.9)),2.));
    if(hs>dens*mix(.35,.95,uP0))continue;
    vec2 o=(h22(id+fl*7.)-.5)*.5;
    float spin=uTime*mix(2.,6.,h21(id+3.))*mix(.3,1.5,uP4)+hs*20.;
    vec2 q=rot(hs*TAU+uTime*mix(.2,1.5,uP4)*(hs-.5))*(f-o);
    float flip=cos(spin);
    vec2 b=vec2(.22*max(abs(flip),.06),.11);
    float d=sdBox(q,b);
    float px=sc*mix(3.,1.5,z)/uRes.y;
    float cov=smoothstep(px,-px,d);
    vec3 cc=wpConfCol(ck,h21(id+fl*3.));
    cc*=(.45+.55*abs(flip))*mix(.6,1.,z);
    cc+=vec3(1.)*pow(abs(flip),24.)*.3;
    col=mix(col,cc,cov*fe);
  }
  return col;
}
@style {"id":"wp-clock","label":"Radial Clock Wipe","desc":"One, two or four glowing hands sweep round from twelve o'clock like a clock, painting in the new clip behind them.","events":[18,5,9,11,6],"weight":"light","params":[["Hands",0,{"steps":["One hand","Two hands","Four hands"]}],["Softness",0.25],["Glow",0.6],["Direction",0,{"steps":["Clockwise","Anticlockwise"]}],["Colour",0.12],["Tint",0.2]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int hk=opt(uP0,3);float n=hk==0?1.:hk==1?2.:4.;
  float a=atan(opt(uP3,2)==0?p.x:-p.x,p.y);
  float u=fract(a/TAU+1.);
  float un=fract(u*n);
  float e=ease3(pr);
  float r=length(p);
  float arc=(un-e)/n*TAU*max(r,.02);
  float sw=mix(.002,.06,uP1)*min(1.,min(e,1.-e)*12.);
  float m=smoothstep(sw+1.5/uRes.y,-sw-1.5/uRes.y,arc);
  vec3 col=mix(TA(uv).rgb,TB(uv).rgb,m);
  float fe=wpEdge(pr);
  vec3 lc=mix(vec3(1.,.97,.92),hsv(uP4,.6,1.),uP5);
  float hand=exp(-abs(arc)/.004)*.9+exp(-abs(arc)/.03)*.35;
  float trail=exp(-max(-arc,0.)/(.25*max(r,.05)))*step(arc,0.)*.18;
  float hub=exp(-r/.03)*.8;
  col+=lc*(hand+trail+hub)*uP2*fe;
  return col;
}
@style {"id":"wp-heart","label":"Heart Iris","desc":"The new clip opens out of a heart shape with a soft glowing rim that beats gently with the music.","events":[4,17,7],"weight":"light","params":[["Rim colour",0,{"steps":["Rose","Gold","White"]}],["Glow",0.6],["Heartbeat",0.4],["Rim width",0.4]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float e=ease3(pr);
  float bt=fract(uBeats);
  float hb=exp(-bt*12.)+.6*exp(-max(bt-.2,0.)*12.)*step(.2,bt);
  float S=max(pow(pr,1.6)*3.6*(1.+hb*.05*uP2*sin(pr*PI)),1e-3);
  float d=sdHeart(p/S+vec2(0.,.08))*S;
  float px=1.5/uRes.y;
  float m=smoothstep(px,-px,d);
  vec3 a=TA(uv).rgb,b=TB(uv).rgb;
  int rk=opt(uP0,3);
  vec3 rc=rk==0?vec3(1.,.45,.6):rk==1?gold(.8):vec3(1.,.97,.95);
  float fe=wpEdge(pr);
  float w=mix(.004,.02,uP3);
  float rim=exp(-abs(d)/w)+exp(-abs(d)/(w*6.))*.4;
  vec3 col=mix(a,b,m);
  col=mix(col,col*mix(vec3(1.),rc,.35)*1.3,exp(-max(-d,0.)/.08)*m*fe*.6);
  col+=rc*rim*uP1*fe*(1.+hb*.4*uP2);
  return col;
}
@style {"id":"wp-star","label":"Star Iris","desc":"A spinning star grows out of the centre with a sparkling rim and opens up onto the new clip.","events":[17,7,18,9,2],"weight":"light","params":[["Points",1,{"ints":[4,8]}],["Spin",0.5],["Glow",0.6],["Sharpness",0.5],["Colour",0,{"steps":["Gold","White","Silver blue"]}]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,4.,8.);
  float mm=mix(n*.8,2.4,uP3);
  float e=ease3(pr);
  float R=pow(pr,1.6)*mix(2.2,4.2,uP3);
  vec2 q=rot(pr*mix(0.,4.,uP1))*p;
  float d=sdStar(q,max(R,1e-4),n,mm);
  float px=1.5/uRes.y;
  float m=smoothstep(px,-px,d);
  int ck=opt(uP4,3);
  vec3 rc=ck==0?gold(.85):ck==1?vec3(1.):vec3(.75,.85,1.);
  float fe=wpEdge(pr);
  vec3 col=mix(TA(uv).rgb,TB(uv).rgb,m);
  float rim=exp(-abs(d)/.004)+exp(-abs(d)/.03)*.35;
  // twinkles riding the rim
  float ang=atan(q.y,q.x);
  float tw=pow(vnoise(vec2(ang*14.,uTime*3.)),6.)*exp(-abs(d)/.01)*3.;
  col+=rc*(rim+tw)*uP2*fe;
  return col;
}
@style {"id":"wp-ink","label":"Ink Bleed","desc":"The new clip bleeds in like wet ink on paper, creeping forward in fingers with a dark pigment edge and a damp halo ahead of it.","events":[4,8,16,12,19,20],"weight":"medium","params":[["Direction",0,{"steps":["Left to right","Right to left","Bottom up","Top down"]}],["Bleed",0.6],["Pigment",0.6],["Wet halo",0.4]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();int dk=opt(uP0,4);
  vec2 ax=wpAxis(uv,dk);
  float L=mix(.08,.35,uP1);
  float off=(fbm(vec2(ax.y*5.,ax.x*1.5)+3.)-.5)*L+(vnoise(vec2(ax.y*30.,ax.x*6.))-.5)*L*.3;
  float F=mix(-L*.7-.04,1.+L*.7+.04,pr);
  float field=F-ax.x+off;       // > 0: wet with the new clip
  float px=1.5/uRes.y;
  float m=smoothstep(-px,px,field);
  float fe=wpEdge(pr);
  vec3 a=TA(uv).rgb;
  float halo=exp(-max(-field,0.)/.06)*(1.-m)*uP3*fe;
  a=mix(a,TAl(uv,2.5).rgb*1.08+.02,halo*.8);
  vec3 b=TB(uv).rgb;
  float pig=exp(-max(field,0.)/.012)*m*uP2*fe;
  float gran=vnoise(uv*uRes*.25)*.5+.5;
  b*=1.-pig*.6*gran;
  b=mix(b,b*vec3(.75,.8,.95),pig*.5);
  return mix(a,b,m);
}
@style {"id":"wp-burn","label":"Burn Edge","desc":"The old clip burns away like paper: a glowing ember edge eats across it, leaving a charred rim, and the new clip shows through the hole.","events":[1,2,16,19,20],"weight":"medium","params":[["Start",0,{"steps":["Centre","Bottom","Several spots"]}],["Ember glow",0.7],["Char width",0.5],["Roughness",0.6]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int sk=opt(uP0,3);
  float dist;float maxD;
  if(sk==0){dist=length(p);maxD=length(A*.5);}
  else if(sk==1){dist=uv.y;maxD=1.;}
  else{dist=1e3;for(int i=0;i<4;i++){vec2 c=(h22(vec2(float(i),4.2))-.5)*A*.8;dist=min(dist,length(p-c));}maxD=length(A)*.75;}
  float n=(fbm(p*3.5+2.)-.5)*.45*uP3+(vnoise(p*22.)-.5)*.05*uP3;
  float R=mix(-.3,maxD+.35,pr);
  float field=R-dist+n;          // > 0: burnt through
  float px=1.5/uRes.y;
  float m=smoothstep(-px,px,field);
  float fe=wpEdge(pr);
  vec3 a=TA(uv).rgb;
  float cw=mix(.02,.09,uP2);
  float ch=smoothstep(-cw,0.,field)*(1.-m);
  a=mix(a,a*vec3(.35,.22,.12)*.6,ch*fe);
  a=mix(a,vec3(.04,.025,.015),smoothstep(-cw*.35,0.,field)*(1.-m)*fe);
  vec3 b=TB(uv).rgb;
  b*=1.-exp(-max(field,0.)/.02)*.35*fe;
  b+=vec3(1.,.45,.12)*exp(-max(field,0.)/.08)*.18*uP1*fe;
  vec3 col=mix(a,b,m);
  float fl=.7+.3*vnoise(p*40.+uTime*6.);
  float emb=exp(-abs(field)/.004)*1.4+exp(-abs(field)/.018)*.5;
  col+=mix(vec3(1.,.35,.05),vec3(1.,.85,.45),exp(-abs(field)/.003))*emb*fl*uP1*fe;
  // sparks lifting from the edge
  vec2 sg=p*vec2(60.,30.)+vec2(0.,uTime*8.);vec2 sid=floor(sg);
  float sp=step(.93,h21(sid))*smoothstep(.15,0.,length(fract(sg)-.5))*exp(-abs(field+.02)/.03);
  col+=vec3(1.,.6,.2)*sp*uP1*fe*1.5;
  return col;
}
@style {"id":"wp-shard","label":"Shard Wipe","desc":"The old clip breaks into glass shards that twist and fall away, uncovering the new clip underneath.","events":[6,15,10,9,3],"weight":"heavy","params":[["Shard size",0.45],["Direction",0,{"steps":["From centre","Left to right","Top down"]}],["Edge shine",0.6],["Spin",0.5]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float c=mix(.07,.18,uP0);
  int dk=opt(uP1,3);
  float maxR=length(A*.5);
  vec3 col=TB(uv).rgb;
  vec2 cell=floor(p/c);
  float best=2.;
  for(int j=0;j<9;j++){
    vec2 id=cell+vec2(float(j%3)-1.,float(j/3)-1.);
    vec2 v00=wpVert(id,c),v10=wpVert(id+vec2(1.,0.),c),v01=wpVert(id+vec2(0.,1.),c),v11=wpVert(id+vec2(1.,1.),c);
    bool diag=h21(id+5.1)>.5;
    for(int t=0;t<2;t++){
      vec2 a,b,cc;
      if(diag){a=v00;b=t==0?v10:v11;cc=t==0?v11:v01;}
      else{a=t==0?v00:v10;b=t==0?v10:v11;cc=v01;}
      vec2 C=(a+b+cc)/3.;
      float hs=h21(id*1.7+float(t)*9.3);
      float del=dk==0?length(C)/maxR:dk==1?C.x/A.x+.5:.5-C.y;
      del=clamp(del,0.,1.)*.85+hs*.15;
      float st=clamp((pr-del*.62)/.38,0.,1.);
      if(st>=1.)continue;
      float e=st*st;
      vec2 dir=dk==0?normalize(C+vec2(1e-4)):dk==1?vec2(.6,0.):vec2(0.,.3);
      dir+=vec2((hs-.5)*.5,-1.2*e);
      float s=1.-e*.8;
      float ang=e*(hs-.5)*mix(1.,9.,uP3);
      vec2 lp=rot(-ang)*(p-C-dir*e*c*1.2)/max(s,.05)+C;
      float d=wpTri(lp,a,b,cc);
      if(d<0.&&st<best){
        best=st;
        vec3 sc=TA(lp/A+.5).rgb;
        float tilt=cos(ang*1.3);
        sc*=mix(1.,.55+.45*abs(tilt),step(.001,st));
        sc+=vec3(.9,.95,1.)*pow(max(sin(ang*2.+hs*6.),0.),10.)*.4*uP2*step(.001,st);
        float ed=-d;
        float crk=smoothstep(del*.62-.12,del*.62,pr);
        sc+=vec3(.9,.95,1.)*(exp(-ed/.0015)*.8+exp(-ed/.006)*.15)*crk*uP2;
        sc*=1.-e*.5;
        col=mix(col,sc,fillAA(d));
      }
    }
  }
  return col;
}
@style {"id":"wp-blinds","label":"Blinds Wipe","desc":"Giant slats flip over one after another like venetian blinds, the old clip on their front and the new clip on their back.","events":[5,7,8,11,14],"weight":"light","params":[["Slats",6,{"ints":[4,24]}],["Direction",0,{"steps":["Horizontal slats","Vertical slats"]}],["Stagger",0.6],["Shading",0.6]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();
  bool vert=opt(uP1,2)==1;
  float n=irange(uP0,4.,24.);
  float a=vert?uv.x:uv.y;float o=vert?uv.y:1.-uv.x;
  float t=a*n;float k=floor(t);float v=fract(t)-.5;
  float st=uP2;
  float e=ease3(clamp(pr*(1.+st)-st*(o*.7+k/n*.3),0.,1.));
  float th=e*PI;float cs=cos(th);
  float hw=.5*abs(cs);
  float apx=1.5*n/(vert?uRes.x:uRes.y);
  float hw2=hw+apx*2.*smoothstep(.42,.5,hw);
  float m=smoothstep(hw2+apx,hw2-apx,abs(v));
  float u=clamp(v/max(abs(cs),1e-3),-.5,.5);
  float ac=(k+.5+u)/n;
  vec2 suv=vert?vec2(ac,uv.y):vec2(uv.x,ac);
  vec3 face=cs>0.?TA(suv).rgb:TB(suv).rgb;
  float lit=mix(1.,.3+.7*pow(abs(cs),.6),uP3);
  float spec=pow(max(1.-abs(abs(cs)-.75)*5.,0.),3.)*.3*uP3*step(abs(cs),.99);
  face=face*lit*(1.+u*sin(th)*.6*uP3)+vec3(1.,.97,.92)*spec;
  vec3 behind=TB(uv).rgb*.35*(1.-e*.5);
  return mix(behind,face,m);
}
@style {"id":"wp-wave","label":"Wave Wipe","desc":"A liquid wave rolls across with a foaming bright crest, bending both pictures as it passes and leaving ripples behind.","events":[2,19,20,15,9],"weight":"light","params":[["Direction",0,{"steps":["Left to right","Right to left","Bottom up","Top down"]}],["Wave height",0.5],["Refraction",0.5],["Crest glow",0.5]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  int dk=opt(uP0,4);
  vec2 ax=wpAxis(uv,dk);vec2 dv=wpDirV(dk);
  float amp=mix(.01,.06,uP1);
  float t=uTime;
  float off=sin(ax.y*7.+t*3.)*amp+sin(ax.y*17.3-t*2.2)*amp*.35+(vnoise(vec2(ax.y*12.,t))-.5)*amp*.6;
  float F=mix(-amp*2.-.06,1.+amp*2.+.06,ease3(pr));
  float field=F-ax.x+off;
  float fe=wpEdge(pr);
  float w=.05;
  float bump=-field/w*exp(-pow(abs(field/w),2.));
  float rip=sin(field*90.-t*12.)*exp(-max(field,0.)*7.)*step(0.,field);
  vec2 disp=dv*(bump*.035+rip*.004)*uP2*fe;
  vec3 a=TA(uv+disp).rgb,b=TB(uv+disp*.7).rgb;
  float px=1.5/uRes.y;
  float m=smoothstep(-px*2.,px*2.,field);
  vec3 col=mix(a,b,m);
  float foam=exp(-abs(field)/.006)*(.6+.4*vnoise(vec2(ax.y*80.,t*3.)))+exp(-abs(field+.012)/.01)*.35*vnoise(vec2(ax.y*40.,t*2.));
  col+=vec3(.9,.97,1.)*foam*uP3*fe*1.2;
  col+=vec3(.5,.75,1.)*exp(-max(field,0.)/.08)*m*.12*uP3*fe;
  return col;
}
@style {"id":"wp-glow","label":"Glow Dissolve","desc":"The new clip glows in through the old one, brightest parts first, inside a soft warm bloom that settles into the clean picture.","events":[4,7,12,16,8,5],"weight":"light","params":[["Glow",0.6],["Warmth",0.4],["Order",0,{"steps":["Bright first","Dark first","Soft noise"]}],["Softness",0.5]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();
  vec3 a=TA(uv).rgb,b=TB(uv).rgb;
  vec3 bb=TBl(uv,3.).rgb,ab=TAl(uv,3.).rgb;
  int ok=opt(uP2,3);
  float k=ok==0?1.-luma(bb):ok==1?luma(bb):fbm((uv-.5)*A*4.+3.);
  k=clamp(k,0.,1.);
  float s=mix(.08,.6,uP3);
  float m=clamp((pr*(1.+s)-k)/s,0.,1.);
  m=m*m*(3.-2.*m);
  float fe=sin(pr*PI);
  vec3 warm=mix(vec3(1.),vec3(1.2,1.,.75),uP1);
  vec3 col=mix(a,b,m);
  vec3 bloom=(TAl(uv,5.).rgb*(1.-pr)+TBl(uv,5.).rgb*pr)+max(mix(ab,bb,m)-.4,0.)*1.5;
  col+=bloom*warm*uP0*fe*.8;
  col+=mix(bb,vec3(1.),.3)*warm*m*(1.-m)*4.*uP0*.35*fe;
  return col;
}

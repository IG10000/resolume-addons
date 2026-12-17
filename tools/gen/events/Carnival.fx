@family {"family":"Carnival","fid":"IECV","name":"IM Carnival","kind":"source","group":"Carnival & Festival","desc":"IMMINENCE: feathers, sequins, streamers, drum rings, confetti, powder and festoon lights for carnivals, festivals, halftime and parties."}
@common
float cvSq(float x){return x*x;}
// band colour sets: 0 Fiesta, 1 Tropic, 2 Royal, 3 Sunset, 4 Neon, 5 Brand colours
vec3 cvCol(int s,float i){
  int k=int(mod(floor(i),5.));
  if(s==5){return mod(float(k),2.)<.5?uBrandA:uBrandB;}
  if(s==0){return k==0?vec3(.95,.1,.12):k==1?vec3(1.,.55,.02):k==2?vec3(1.,.85,.05):k==3?vec3(.05,.7,.25):vec3(.1,.35,.95);}
  if(s==1){return k==0?vec3(.95,.1,.55):k==1?vec3(1.,.5,.05):k==2?vec3(.05,.8,.75):k==3?vec3(.6,.9,.1):vec3(1.,.85,.1);}
  if(s==2){return k==0?vec3(.45,.1,.75):k==1?vec3(1.,.75,.2):k==2?vec3(.15,.3,.95):k==3?vec3(.95,.92,1.):vec3(.85,.15,.6);}
  if(s==3){return k==0?vec3(.95,.15,.1):k==1?vec3(1.,.5,.1):k==2?vec3(1.,.4,.55):k==3?vec3(1.,.78,.2):vec3(.55,.15,.65);}
  return k==0?vec3(.05,.9,1.):k==1?vec3(1.,.1,.8):k==2?vec3(.5,1.,.1):k==3?vec3(1.,.95,.1):vec3(.25,.3,1.);
}
vec3 cvFinish(vec3 c,vec2 uv){c=aces(max(c,0.)*1.1);return max(c+grainN(uv)*.01,0.);}
float cvStar(vec2 d,float s){float r=length(d)/s;vec2 a=abs(d)/s;return exp(-r*r*50.)+exp(-r*8.)*.2+exp(-a.x*60.)*exp(-a.y*3.)+exp(-a.y*60.)*exp(-a.x*3.);}
@style {"id":"cv-feathers","label":"Feather Fans","desc":"Big carnival plume fans: feathers with fine barbs and shimmering eye tips that sway and open wider on the beat.","events":[20,2,9,17],"weight":"medium","params":[["Feathers",6,{"ints":[7,21]}],["Spread",0.55],["Sway",0.4],["Colours",0,{"steps":["Fiesta","Tropic","Royal","Sunset","Neon","Brand colours"]}],["Beat open",0.5],["Shimmer",0.5],["Fans",1,{"steps":["One","Three"]}]]}
vec3 cvFeather(vec2 p,vec2 c,float sc,float n,float spread,float sway,int cs,float k,float fanId,inout float cover){
  vec2 d=(p-c)/sc;
  float a=atan(d.x,d.y);float r=length(d);
  float sp=spread*(1.+k*.12);
  float fi=clamp(floor((a/sp+.5)*(n-1.)+.5),0.,n-1.);
  vec3 col=vec3(0.);
  for(int j=-1;j<=1;j++){
    float kf=fi+float(j);if(kf<0.||kf>n-1.)continue;
    float th=(kf/(n-1.)-.5)*sp+sway*sin(uTime*1.1+kf*.4+fanId)*.06;
    vec2 ax=vec2(sin(th),cos(th));vec2 pe=vec2(ax.y,-ax.x);
    float u=dot(d,ax),v=dot(d,pe);
    float L=mix(.85,1.,h11(kf*3.1+fanId));
    float x=u/L;if(x<0.||x>1.08)continue;
    float w=.11*pow(max(sin(PI*clamp(x*.92+.04,0.,1.)),0.),.55)*smoothstep(.05,.25,x);
    float edge=w*(.88+.12*vnoise(vec2(x*40.,sign(v)*3.+kf)));
    float px=1.5/uRes.y/sc;
    float vane=smoothstep(edge+px*2.,edge-px*2.,abs(v));
    float barb=.75+.25*sin((x*1.2+abs(v)*2.2)*260.);
    float shaft=smoothstep(.006+px,.002,abs(v))*step(x,1.);
    vec3 cb=cvCol(cs,mod(kf,2.)),ct=cvCol(cs,2.+mod(kf,2.));
    vec3 fc=mix(cb*.35,cb,smoothstep(.1,.5,x));fc=mix(fc,ct,smoothstep(.55,.95,x));
    vec2 eyeC=vec2(.86,0.);float ed=length(vec2(x-.86,v)*vec2(1.,1.4));
    float eye=smoothstep(.055+px,.055-px,ed);float eye2=smoothstep(.03+px,.03-px,ed);
    float sh=.5+.5*sin(uTime*2.+kf+x*6.);
    fc=mix(fc,mix(ct,vec3(.1,.9,.8),.5)*(1.+sh*.6),eye);fc=mix(fc,vec3(.05,.08,.35),eye2);
    fc*=barb*(.55+.45*(1.-abs(v)/max(w,1e-3)));
    float a1=max(vane*(1.-cover*.6),0.);
    col+=fc*a1+vec3(1.,.95,.85)*shaft*.25*a1;
    cover=max(cover,vane);
  }
  return col;
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP3,6);float k=kick()*uP4;
  float n=irange(uP0,7.,21.);float spread=mix(1.2,2.9,uP1);
  vec3 col=vec3(.02,.01,.03)+cvCol(cs,0.)*.05*exp(-length(p-vec2(0.,-.5))*1.5);
  float cover=0.;
  col+=cvFeather(p,vec2(0.,-.55),.95,n,spread,uP2,cs,k,0.,cover);
  if(opt(uP6,2)==1){
    vec3 s=cvFeather(p,vec2(-.62*A.x,-.6),.6,n,spread*.8,uP2,cs,k,3.,cover);
    s+=cvFeather(p,vec2(.62*A.x,-.6),.6,n,spread*.8,uP2,cs,k,6.,cover);
    col+=s*.85;
  }
  vec2 g=p*14.;vec2 gi=floor(g);float h=h21(gi);
  float tw=pow(max(sin(uTime*2.+h*60.),0.),20.)*step(h,.15)*uP5;
  col+=vec3(1.,.95,.9)*cvStar(g-gi-.5-(h22(gi)-.5)*.5,.7)*tw*cover;
  return cvFinish(col*1.1,uv);
}
@style {"id":"cv-sequins","label":"Sequin Shimmer","desc":"A wall of overlapping sequins that tilt in rolling waves, catching the light in bright glints that ripple on the beat.","events":[20,2,9,17],"weight":"medium","params":[["Sequin size",0.6],["Wave speed",0.4],["Colours",2,{"steps":["Fiesta","Tropic","Royal","Sunset","Neon","Brand colours"]}],["Colour mix",0.15],["Sparkle",0.6],["Beat ripple",0.5],["Metal",0,{"steps":["Coloured","Gold","Silver"]}]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,6);float k=kick()*uP5;int mt=opt(uP6,3);
  float S=mix(50.,12.,uP0);
  vec2 q=p*S;
  float row=floor(q.y*1.25);float xo=mod(row,2.)*.5;
  vec3 col=vec3(.01);
  for(int j=0;j<2;j++){
    float rr=row-float(j);
    float xo2=mod(rr,2.)*.5;
    vec2 cc=vec2(floor(q.x-xo2)+.5+xo2,(rr+.5)/1.25);
    for(int i=-1;i<=1;i++){
      vec2 c=cc+vec2(float(i),0.);
      vec2 d=q-c;float l=length(d);float R=.62;
      float px=S*1.5/uRes.y;
      float disc=smoothstep(R+px,R-px,l);
      if(disc<=0.)continue;
      vec2 id=vec2(c.x*2.,rr);
      float t=uTime*mix(.3,2.,uP1);
      float wv=sin(c.x*.16-t+sin(rr*.12+t*.3)*2.)*.9+sin(c.y*.2+t*.7)*.4+(h21(id)-.5)*.9;
      float ring=length(c/S)*6.-uBeats*TAU*.5;
      wv+=k*1.5*sin(ring)*exp(-fract(uBeats)*2.);
      vec3 n=normalize(vec3(cos(wv)*.45,sin(wv*1.3+h21(id+7.)*3.)*.45,1.));
      vec3 L=normalize(vec3(.3,.6,1.));
      float spec=pow(max(dot(reflect(-L,n),vec3(0.,0.,1.)),0.),70.);
      float dif=max(dot(n,L),0.);
      vec3 base=mt==1?vec3(1.,.72,.25):mt==2?vec3(.85,.88,.95):mix(cvCol(cs,0.),cvCol(cs,floor(h21(id+3.)*5.)),uP3);
      float hole=mix(1.,smoothstep(.05,.09,l),.6);
      float rim=smoothstep(R*.75,R,l)*.35;
      vec3 sc=base*(.06+.5*pow(dif,4.)+rim)*hole+mix(base,vec3(1.),.45)*spec*uP4*3.*hole;
      sc*=.85+.3*smoothstep(R,0.,l+d.y*.5);
      col=mix(col*(1.-.5*disc*smoothstep(R*1.15,R*.7,length(d+vec2(0.,.12)))),sc,disc);
    }
  }
  return cvFinish(col*1.2,uv);
}
@style {"id":"cv-streamers","label":"Parade Streamers","desc":"Long fabric streamers flow across the screen in waves, twisting to show their two-tone sides, bouncing on the beat.","events":[20,2,9,17],"weight":"light","params":[["Streamers",4,{"ints":[4,12]}],["Flow speed",0.45],["Wave",0.5],["Colours",0,{"steps":["Fiesta","Tropic","Royal","Sunset","Neon","Brand colours"]}],["Width",0.5],["Beat bounce",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP3,6);float k=kick()*uP5;
  float n=irange(uP0,4.,12.);float t=uTime*mix(.2,2.,uP1);float px=1.5/uRes.y;
  vec3 col=vec3(.015,.01,.02);
  for(int i=0;i<12;i++){
    float fi=float(i);if(fi>=n)break;
    float h=h11(fi*5.3+1.);
    float base=mix(.42,-.42,(fi+.5)/n)+(h-.5)*.05;
    float ph=p.x*mix(2.,4.,h)-t*mix(.8,1.3,h)+fi*1.9;
    float y=base+uP2*.09*(sin(ph)+.4*sin(ph*2.3+fi))*(1.+k*.6);
    float tw=cos(p.x*mix(1.2,2.6,h11(fi*2.7))-t*.7+fi*3.);
    float w=mix(.015,.05,uP4)*(.15+.85*abs(tw));
    float dd=abs(p.y-y);
    float m=smoothstep(w+px,w-px,dd);
    vec3 c=tw>0.?cvCol(cs,fi):cvCol(cs,fi+2.)*.75;
    float sh=.55+.45*abs(tw);
    float hl=sqrt(max(1.-dd/max(w,1e-4),0.));
    c*=sh*(.7+.3*hl);
    c+=vec3(1.)*pow(abs(tw),12.)*.35*hl;
    col=mix(col*(1.-.4*smoothstep(w*2.5,w,dd)),c,m);
  }
  return cvFinish(col*1.15,uv);
}
@style {"id":"cv-drums","label":"Drum Pulse Rings","desc":"Rings of light burst out from drum hit points in turn on each beat, trailing sparks of coloured dust.","events":[20,2,9,17],"weight":"medium","params":[["Drums",2,{"ints":[1,6]}],["Ring speed",0.5],["Ring width",0.4],["Colours",0,{"steps":["Fiesta","Tropic","Royal","Sunset","Neon","Brand colours"]}],["Dust",0.5],["Core glow",0.5],["Hit every",0,{"steps":["Beat","2 beats","Bar"]}]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP3,6);
  float n=irange(uP0,1.,6.);float per=opt(uP6,3)==0?1.:opt(uP6,3)==1?2.:4.;
  float spd=mix(.4,1.6,uP1);float px=1.5/uRes.y;
  vec3 col=vec3(.01,.008,.015);
  for(int i=0;i<6;i++){
    float fi=float(i);if(fi>=n)break;
    vec2 c=n<1.5?vec2(0.):vec2(((fi+.5)/n-.5)*A.x*.8,.12*sin(fi*2.3));
    vec3 cc=cvCol(cs,fi);
    for(int g=0;g<3;g++){
      float hb=uBeats/per-fi/n-float(g);
      float hi=floor(hb);float age=fract(hb)+float(g);
      float tS=age*per*secPerBeat();
      if(tS>3.)continue;
      float R=tS*spd*.5*(1.-exp(-tS*3.))+tS*spd*.1;
      float r=length(p-c);
      float w=mix(.004,.03,uP2)*(1.+tS*.8);
      float fade=exp(-tS*1.4);
      float ring=exp(-cvSq((r-R)/w))*fade;
      col+=cc*ring*1.4;
      col+=cc*exp(-max(r-R,0.)/.05)*smoothstep(R,0.,r)*fade*.12;
      float an=atan(p.y-c.y,p.x-c.x);
      float seg=floor(an/TAU*48.);float hs=h11(seg+hi*13.+fi*7.);
      float dr=R*mix(.6,1.25,hs);
      vec2 dp=c+vec2(cos((seg+.5)/48.*TAU),sin((seg+.5)/48.*TAU))*dr;
      float dust=exp(-length(p-dp)/.006)*step(hs,.6)*fade*uP4;
      col+=mix(cc,vec3(1.),.4)*dust*1.5;
    }
    float hb0=fract(uBeats/per-fi/n);
    float hit=exp(-hb0*per*secPerBeat()*5.);
    col+=cc*exp(-length(p-c)/.05)*uP5*(.25+.9*hit);
  }
  return cvFinish(col,uv);
}
@style {"id":"cv-glitter","label":"Mask Glitter","desc":"An abstract mirrored ornament of sweeping wings and plumes, filled with twinkling glitter, outlined in gold and set with gems. No faces.","events":[20,17,2,4],"weight":"medium","params":[["Size",0.55],["Glitter",0.6],["Twinkle speed",0.5],["Colours",2,{"steps":["Fiesta","Tropic","Royal","Sunset","Neon","Brand colours"]}],["Gems",0.6],["Beat sparkle",0.45],["Sway",0.3]]}
float cvEll(vec2 p,vec2 c,vec2 r,float a){vec2 q=rot(a)*(p-c);return (length(q/r)-1.)*min(r.x,r.y);}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP3,6);float k=kick()*uP5;
  float sz=mix(.6,1.4,uP0);
  vec2 q=p/sz;q.y-=.02*sin(uTime*.8)*uP6;
  vec2 m=vec2(abs(q.x),q.y);
  float flap=sin(uTime*1.2)*.06*uP6;
  float d=cvEll(m,vec2(.26,.1),vec2(.24,.13),-.5-flap);
  d=min(d,cvEll(m,vec2(.2,-.14),vec2(.15,.08),.45+flap));
  d=min(d,cvEll(m,vec2(.07,.27),vec2(.04,.16),-.35));
  d=min(d,cvEll(m,vec2(0.,0.),vec2(.05,.16),0.));
  d=min(d,cvEll(m,vec2(.46,.2),vec2(.1,.04),-.9-flap));
  float px=1.5/uRes.y/sz;
  float fill=smoothstep(px,-px,d);
  float outl=lineAA(d*sz,.004*sz)+lineAA((d+.02)*sz,.0015*sz)*fill;
  vec3 c1=cvCol(cs,0.),c2=cvCol(cs,1.),c3=cvCol(cs,2.);
  float gq=mix(60.,140.,uP1);
  vec2 gp=m*gq;vec2 gi=floor(gp);float h=h21(gi);
  float ph=uTime*mix(.5,3.,uP2)+h*40.;
  float tw=pow(.5+.5*sin(ph),10.)*1.6+k*step(h,.3);
  vec3 gc=mix(mix(c1,c2,smoothstep(-.1,.3,m.x-m.y*.5)),c3,smoothstep(.2,.45,length(m-vec2(.3,.1))));
  float sw=.5+.5*sin(m.x*8.-m.y*5.+uTime*.6);
  vec3 col=gc*(.25+.35*sw)*fill;
  col+=mix(gc,vec3(1.),.5)*tw*smoothstep(.3,.0,length(fract(gp)-.5))*fill*1.3;
  col+=vec3(1.,.78,.32)*outl*1.2;
  float gem=0.;vec3 gcol=vec3(0.);
  vec2 gs[5]=vec2[5](vec2(0.,.0),vec2(0.,.17),vec2(0.,-.14),vec2(.07,.4),vec2(.5,.22));
  for(int i=0;i<5;i++){
    float gd=length(m-gs[i])-mix(.035,.02,float(i>0));
    float gm=smoothstep(px,-px,gd);
    vec2 ln=(m-gs[i])/.035;
    float sp=pow(max(1.-length(ln-vec2(-.35,.35)),0.),3.);
    gcol+=(cvCol(cs,float(i)+3.)*(.4+.6*(1.-length(ln)*.5))+vec3(1.)*sp)*gm*uP4;
    gcol+=vec3(1.,.78,.32)*lineAA(gd*sz,.003*sz)*uP4;
  }
  col=col+gcol;
  vec2 bg=p*20.;vec2 bi=floor(bg);float bh=h21(bi+9.);
  col+=vec3(1.,.95,.9)*cvStar(bg-bi-.5,.5)*pow(max(sin(uTime*1.5+bh*50.),0.),16.)*step(bh,.06)*(1.-fill);
  col+=gc*.06*exp(-length(q)*2.);
  return cvFinish(col*1.15,uv);
}
@style {"id":"cv-sunrays","label":"Samba Sun Rays","desc":"A hot carnival sunburst: two-colour rays turn and curl around a glowing sun that pulses on the beat.","events":[20,2,9,17],"weight":"light","params":[["Rays",8,{"ints":[8,32]}],["Spin",0.3],["Curl",0.3],["Colours",3,{"steps":["Fiesta","Tropic","Royal","Sunset","Neon","Brand colours"]}],["Sun size",0.4],["Beat pulse",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP3,6);float k=kick()*uP5;
  float n=irange(uP0,8.,32.);
  float r=length(p);float a=atan(p.y,p.x);
  float sw=a+uTime*mix(0.,.6,uP1)+uP2*2.5*log(r+.05);
  float v=sw/TAU*n;
  float v2=(atan(-p.y,-p.x)+PI+uTime*mix(0.,.6,uP1)+uP2*2.5*log(r+.05))/TAU*n;
  float st=abs(fract(v)-.5);
  float fw=max(min(fwidth(v),fwidth(v2)),1e-4);
  float sel=smoothstep(.25-fw,.25+fw,st);
  vec3 ca=cvCol(cs,0.),cb=cvCol(cs,1.),cc=cvCol(cs,3.);
  vec3 col=mix(ca,cb,sel)*(.45+.55*exp(-r*1.2));
  col*=.75+.25*smoothstep(.0,.6,r);
  float R=mix(.08,.28,uP4)*(1.+k*.12);
  float px=1.5/uRes.y;
  float disc=smoothstep(R+px,R-px,r);
  vec3 sun=mix(cc,vec3(1.,.97,.85),smoothstep(R,0.,r)*.8);
  sun*=.9+.1*sin(r/R*20.-uTime*2.);
  col=mix(col,sun*1.3,disc);
  col+=cc*exp(-max(r-R,0.)/(R*.6))*(.6+.6*k)*(1.-disc);
  col+=vec3(1.)*lineAA(r-R*1.18,.004)*.5;
  col*=1.-.3*smoothstep(.5,1.1,r);
  return cvFinish(col,uv);
}
@style {"id":"cv-confetti","label":"Confetti Swirl","desc":"Bright paper confetti tumbles in a slow whirlwind around the centre, flipping and catching the light, bursting outward on the beat.","events":[20,2,9,17,18],"weight":"medium","params":[["Amount",0.55],["Swirl speed",0.35],["Fall speed",0.3],["Colours",0,{"steps":["Fiesta","Tropic","Royal","Sunset","Neon","Brand colours"]}],["Piece size",0.45],["Beat burst",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP3,6);float k=kick()*uP5;
  vec3 col=vec3(.012,.01,.02);
  float r=length(p);
  for(int L=0;L<3;L++){
    float z=float(L)/2.;
    float sw=uTime*mix(.05,.5,uP1)*mix(.6,1.,z)*(1.+.5/(r+.3));
    vec2 q=rot(sw)*p*(1.-k*.05*z);
    float sc=mix(16.,6.,z)/mix(.6,1.5,uP4);
    q=q*sc+vec2(float(L)*17.,uTime*mix(0.,1.2,uP2)*mix(.6,1.,z));
    vec2 id=floor(q);vec2 f=fract(q)-.5;
    float h=h21(id+float(L)*31.);
    if(h>mix(.1,.7,uP0))continue;
    vec2 o=(h22(id+5.)-.5)*.35;
    float spin=uTime*mix(1.,4.,h21(id+2.))+h*30.;
    vec2 d=rot(spin*.3+h*6.)*(f-o);
    float flip=cos(spin);
    float shape=h21(id+8.);
    float pxs=sc*1.5/uRes.y;
    float m;
    if(shape<.6)m=smoothstep(pxs,-pxs,sdBox(d,vec2(.2,.11*max(abs(flip),.08))));
    else m=smoothstep(pxs,-pxs,length(d*vec2(1.,1./max(abs(flip),.1)))-.14);
    vec3 c=cvCol(cs,floor(h21(id+11.)*5.));
    float lit=.45+.55*abs(flip)+.4*pow(max(flip,0.),8.);
    col=mix(col,c*lit*mix(.5,1.,z),m);
  }
  col*=1.+k*.2;
  return cvFinish(col*1.15,uv);
}
@style {"id":"cv-ribbons","label":"Ribbon Dance","desc":"Glowing gymnast ribbons loop and spiral through the air, each a long tapering trail that swirls harder on the beat.","events":[20,2,16,17],"weight":"heavy","params":[["Ribbons",2,{"ints":[1,4]}],["Speed",0.45],["Size",0.6],["Colours",1,{"steps":["Fiesta","Tropic","Royal","Sunset","Neon","Brand colours"]}],["Width",0.5],["Glow",0.5],["Beat swirl",0.4]]}
vec2 cvPath(float s,float fi,float sz){
  return vec2(sin(s*1.3+fi*2.1)*.62+sin(s*2.9+fi)*.22,sin(s*1.7+fi*1.3)*.3+cos(s*3.3+fi*.7)*.12)*sz;
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP3,6);float k=kick()*uP6;
  float n=irange(uP0,1.,4.);float sz=mix(.5,1.,uP2);
  vec3 col=vec3(.01,.008,.02);
  float t=uTime*mix(.2,1.,uP1)+k*.08;
  for(int i=0;i<4;i++){
    float fi=float(i);if(fi>=n)break;
    vec3 c=cvCol(cs,fi);
    float best=9.,bu=0.;
    vec2 a=cvPath(t+fi*1.7,fi,sz);
    for(int j=1;j<=18;j++){
      float u=float(j)/18.;
      vec2 b=cvPath(t+fi*1.7-u*2.2,fi,sz);
      float d=sdSeg(p,a,b);
      if(d<best){best=d;bu=u;}
      a=b;
    }
    float w=mix(.006,.03,uP4)*(1.-bu*.8)*(.6+.4*abs(sin(bu*12.-t*3.)));
    float px=1.5/uRes.y;
    float core=smoothstep(w+px,w-px,best);
    float gl=exp(-best/(.03*(1.-bu*.7)))*uP5;
    float fade=1.-bu;
    col+=c*(core*1.3+gl*.6)*fade+vec3(1.)*core*fade*.3*pow(abs(sin(bu*12.-t*3.)),8.);
  }
  return cvFinish(col,uv);
}
@style {"id":"cv-powder","label":"Colour Powder Clouds","desc":"Clouds of bright festival colour powder burst and billow across the screen, a new burst on every beat group.","events":[20,2,17,15],"weight":"heavy","params":[["Burst every",2,{"steps":["Beat","2 beats","Bar","2 bars"]}],["Cloud size",0.55],["Billow",0.5],["Colours",1,{"steps":["Fiesta","Tropic","Royal","Sunset","Neon","Brand colours"]}],["Density",0.6],["Drift",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP3,6);
  int bo=opt(uP0,4);float per=bo==0?1.:bo==1?2.:bo==2?4.:8.;
  vec3 col=vec3(.02,.015,.025);
  float bi=floor(uBeats/per);float bf=fract(uBeats/per);
  for(int g=3;g>=0;g--){
    float id=bi-float(g);
    float age=(float(g)+bf)*per*secPerBeat();
    vec2 c=(vec2(h11(id*1.7),h11(id*3.1+.5))-.5)*vec2(A.x*.8,.6);
    vec2 dir=normalize(vec2(h11(id*5.3)-.5,.6));
    c+=dir*age*mix(.0,.08,uP5);
    float R=mix(.18,.45,uP1)*(1.-exp(-age*2.5))*(1.+age*.06);
    vec2 q=(p-c)/max(R,.01);
    float t=age*.3+id;
    vec2 w=q+mix(.2,.9,uP2)*vec2(fbm(q*1.6+vec2(t,id)),fbm(q*1.6+vec2(4.,t-id)))-.4;
    float body=smoothstep(1.15,.15,length(w));
    float fb=fbm(w*2.3+id);
    float dens=body*smoothstep(.3,.7,fb+body*.5);
    float fade=exp(-age*mix(.45,.2,uP4));
    dens=clamp(dens*mix(.7,1.5,uP4),0.,1.)*fade;
    vec3 pc=cvCol(cs,mod(id,5.));
    float lit=max(.8+.5*clamp(fbm(w*2.3+id+vec2(-.06,.1))-fb,-.4,.4)*3.+.25*smoothstep(-.5,.8,w.y),.6);
    col=mix(col,pc*lit*1.25,dens);
    col+=pc*body*fade*.15;
  }
  return cvFinish(col*1.2,uv);
}
@style {"id":"cv-festoon","label":"Street Lights Chase","desc":"Strings of festoon bulbs hang across the street and run chase, wave and twinkle patterns locked to the beat.","events":[20,17,4,9],"weight":"medium","params":[["Strings",2,{"ints":[1,5]}],["Pattern",0,{"steps":["Chase","Alternate","Wave","Twinkle"]}],["Speed",0.5],["Colours",6,{"steps":["Fiesta","Tropic","Royal","Sunset","Neon","Brand colours","Warm white"]}],["Glow",0.6],["Bulb size",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP3,7);int pt=opt(uP1,4);
  float n=irange(uP0,1.,5.);
  vec3 col=vec3(.01,.008,.012);
  float px=1.5/uRes.y;
  float spd=mix(.5,4.,uP2);
  for(int i=0;i<5;i++){
    float fi=float(i);if(fi>=n)break;
    float z=n<1.5?1.:fi/(n-1.);
    float y0=mix(.38,-.05,z);float sag=mix(.06,.16,z);
    float span=A.x*.5;
    float xn=p.x/span;
    float y=y0-sag*(1.-xn*xn)+.005*sin(uTime*.7+fi);
    float wire=smoothstep(.0018+px,.0018,abs(p.y-y));
    col+=vec3(.08,.07,.06)*wire;
    float sp=mix(.09,.055,z)*mix(1.4,.8,uP5);
    float bx=floor(p.x/sp+.5);float cx=bx*sp;
    float cy=y0-sag*(1.-cvSq(cx/span))-.018*mix(.7,1.2,z);
    vec2 d=p-vec2(cx,cy);
    float br=mix(.008,.016,z)*mix(.7,1.4,uP5);
    float bulb=smoothstep(br+px,br-px,length(d*vec2(1.,.85)));
    float idx=bx+fi*3.;
    float on;
    float b=uBeats*spd*.5;
    if(pt==0)on=exp(-mod(b-idx*.25,6.)*1.2);
    else if(pt==1)on=.15+.85*(.5+.5*cos(PI*(floor(b)+idx)));
    else if(pt==2)on=.5+.5*sin(idx*.6-b*1.5);
    else on=.25+.75*pow(.5+.5*sin(uTime*mix(1.,4.,h11(idx))+h11(idx*3.)*40.),4.);
    on=clamp(on,0.,1.);
    vec3 bc=cs==6?vec3(1.,.78,.45):cvCol(cs,idx);
    col+=bc*bulb*(.25+1.4*on);
    col+=bc*exp(-length(d)/(br*mix(1.5,4.,uP4)))*on*.6*uP4;
    col+=bc*.02*on*exp(-abs(p.y-cy)*4.)*uP4;
  }
  return cvFinish(col,uv);
}

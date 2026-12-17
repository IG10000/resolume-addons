@family {"family":"Frames","fid":"IEFR","name":"IM Event Frames","kind":"effect","group":"Frames & Borders","desc":"IMMINENCE: frames that dress your clip for the occasion: gold filigree, neon, LED bezel, film gate, broadcast safe, card, brackets, bulb marquee, floral vines, frosted glass, luxe lines and split screens."}
@common
// ---------------- Frames helpers (fr*) ----------------
float frEase(float x){x=clamp(x,0.,1.);return 1.-pow(1.-x,3.);}
// band coordinates for a border between the picture edge (inset m) and width bw:
// u = position along the edge (picture units), v = 0 at the outer line .. 1 at the inner line, side = 0 top/bottom, 1 left/right
void frBand(vec2 p,vec2 A,float m,float bw,out float u,out float v,out float side){
  vec2 b=A*.5-m;vec2 q=abs(p);
  float dx=b.x-q.x,dy=b.y-q.y;
  if(dy<dx){side=0.;u=p.x;v=dy/bw;}else{side=1.;u=p.y;v=dx/bw;}
}
// metal colour ramps
vec3 frMetal(int m,float t){
  t=clamp(t,0.,1.);
  if(m==1)return mix(vec3(.3,.31,.34),vec3(1.),smoothstep(0.,1.,t));
  if(m==2)return mix(vec3(.4,.17,.12),vec3(1.,.8,.7),t)+vec3(.15,.08,.05)*smoothstep(.8,1.,t);
  if(m==3)return mix(vec3(.6),vec3(1.),t);
  return gold(t);
}
@style {"id":"fr-filigree","label":"Gold Filigree Border","desc":"An ornate gold border of original scrollwork: fine rules, curling C-scrolls on a sinuous stem, rosettes in the corners and a shimmer travelling round.","events":[4,7,8,13,17],"weight":"medium","params":[["Inset",0.25],["Width",0.45],["Metal",0,{"steps":["Gold","Silver","Rose gold"]}],["Backing",0.6],["Shimmer",0.5],["Detail",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;
  int mt=opt(uP2,3);int mm=mt==1?1:mt==2?2:0;
  float m=mix(.01,.06,uP0);float bw=mix(.04,.11,uP1);
  float u,v,side;frBand(p,A,m,bw,u,v,side);
  vec2 bo=A*.5-m;
  float inBand=step(0.,v)*step(v,1.);
  float bandAA=smoothstep(-px/bw,px/bw,v)*smoothstep(1.+px/bw,1.-px/bw,v);
  col*=1.-bandAA*uP3*.75;
  col*=1.-(1.-bandAA)*smoothstep(1.5,1.,v)*step(1.,v)*.3*uP3;
  float lw=.0021;
  float ink=0.;
  // outer and inner rules (double inner)
  float dO=abs(v*bw)-lw*1.6,dI=abs((v-1.)*bw)-lw,dI2=abs((v-.86)*bw)-lw*.6;
  ink=max(ink,smoothstep(px,-px,min(min(dO,dI),dI2)));
  // corners: a rosette
  vec2 q=abs(p);vec2 cc=bo-bw*.5;
  bool corner=q.x>bo.x-bw&&q.y>bo.y-bw;
  if(corner){
    vec2 r=q-cc;float rr=length(r);float a=atan(r.y,r.x);
    float petals=rr-bw*.34*(.55+.45*abs(cos(a*4.)));
    float rd=min(abs(petals)-lw,min(abs(rr-bw*.12)-lw,rr-bw*.05));
    rd=min(rd,abs(rr-bw*.45)-lw*.8);
    ink=smoothstep(px,-px,rd);
    ink=max(ink,smoothstep(px,-px,min(dO,dI)));
  }else if(inBand>.5){
    // scrollwork: a stem waving along the band with C-scrolls curling off it
    float P=bw*mix(2.4,1.5,uP5);
    float k=floor(u/P);float f=u-(k+.5)*P;
    float vv=(v-.43)*bw;
    float stem=vv-sin(u/P*TAU)*bw*.16;
    float sd=abs(stem)-lw;
    float flip=mod(k,2.)<.5?1.:-1.;
    vec2 c1=vec2(f-P*.18,vv-flip*bw*.1);
    float rs=bw*.16;float an=atan(c1.y,c1.x*flip);
    float spiral=abs(length(c1)-rs*(.55+.45*fract((an/TAU+.5)*1.)))-lw;
    float scl=max(spiral,-(c1.y*flip)-rs*.2);
    vec2 c2=vec2(f+P*.2,vv+flip*bw*.12);
    float sp2=abs(length(c2)-rs*.75)-lw;
    sp2=max(sp2,c2.y*flip-rs*.2);
    float dot1=length(vec2(f,vv+flip*bw*.2))-lw*2.2;
    ink=max(ink,smoothstep(px,-px,min(min(sd,scl),min(sp2,dot1))));
  }
  // metal shading with a travelling shimmer
  float s=perim(p,bo-bw*.5,.001);
  float sh=exp(-pow(abs(fract(s-uTime*.04)-.5)*14.,2.))*uP4;
  float lt=.55+.25*sin(u*20.+v*3.)+.3*sh;
  vec3 gc=frMetal(mm,lt)+vec3(1.,.95,.85)*sh*.5;
  col=mix(col,gc,ink);
  col+=frMetal(mm,.6)*bandAA*.04+frMetal(mm,.7)*exp(-abs(v-.5)*bw/.02)*inBand*.0;
  return col;
}
@style {"id":"fr-neon","label":"Neon Edge","desc":"Two neon tubes in different colours run round the edge of the picture with rounded corners, a pulse of light chasing round and a glow spilling onto the clip.","events":[3,17,10,15,2],"weight":"light","params":[["Colour",0.92],["Second colour",0.53],["Inset",0.3],["Roundness",0.4],["Glow",0.55],["Chase speed",0.35],["Beat pulse",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;
  float k=kick()*uP6;
  float m=mix(.015,.07,uP2);vec2 b=A*.5-m;float r=mix(.005,.12,uP3);
  float d1=sdRB(p,b,r),d2=sdRB(p,b-.018,max(r-.018,.004));
  vec3 c1=hsv(uP0,.75,1.),c2=hsv(uP1,.75,1.);
  float s=perim(p,b,max(r,.001));
  float chase=pow(.5+.5*cos((s-uTime*mix(.02,.3,uP5))*TAU*2.),8.);
  float g=.45+.45*uP4;
  float t1=exp(-pow(d1/.0035,2.)),t2=exp(-pow(d2/.0028,2.));
  float c1c=exp(-pow(d1/.0012,2.)),c2c=exp(-pow(d2/.001,2.));
  float h1=exp(-abs(d1)/(.012+.02*uP4)),h2=exp(-abs(d2)/(.01+.015*uP4));
  col*=1.-.25*smoothstep(0.,.02,d1);
  col+=c1*(t1+h1*g*(1.+k))*(1.+chase*.6)+vec3(1.)*c1c*.7;
  col+=c2*(t2*.9+h2*g*.8*(1.+k))*(1.+(1.-chase)*.3)+vec3(1.)*c2c*.6;
  return col;
}
@style {"id":"fr-led","label":"LED Bezel","desc":"A dark bezel made of real-looking LED dots round the picture, running colour waves, chases or sparkles, with a fine bright inner edge.","events":[3,10,14,6,2],"weight":"medium","params":[["Width",0.35],["Dot pitch",0.5],["Pattern",0,{"steps":["Rainbow wave","Colour chase","Sparkle","Beat flash"]}],["Colour",0.6],["Speed",0.4],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;
  float bw=mix(.025,.09,uP0);vec2 b=A*.5-bw;
  float d=sdBox(p,b);
  float band=smoothstep(-px,px,d);
  float pitch=mix(.006,.016,uP1);
  vec2 g=p/pitch;vec2 id=floor(g);vec2 f=fract(g)-.5;
  vec2 cp=(id+.5)*pitch;
  float s=perim(cp,b+bw*.5,.001);
  int pt=opt(uP2,4);
  float t=uTime*mix(.05,.5,uP4);
  vec3 lc;
  if(pt==0)lc=hsv(s*2.-t,.85,1.);
  else if(pt==1){float ch=fract(s*6.-t*2.);lc=hsv(uP3,.8,1.)*smoothstep(.0,.15,ch)*smoothstep(.6,.3,ch)+hsv(uP3+.5,.8,1.)*.08;}
  else if(pt==2){vec2 h=h22(id);float tw=pow(.5+.5*sin(uTime*(2.+h.x*4.)+h.y*50.),12.);lc=mix(hsv(uP3,.6,1.)*.12,vec3(1.),tw);}
  else{float e=flashEnv(1.,6.,uP5>.5?1.:0.);lc=hsv(uP3+.1*floor(uBeats),.8,1.)*(.12+.88*e);}
  float dot=smoothstep(.36,.24,length(f));
  float sub=.75+.25*sin(f.x*TAU*1.5);
  vec3 led=lc*dot*sub*1.15+lc*exp(-length(f)*4.)*.15;
  vec3 bez=vec3(.015)+led;
  col=mix(col,bez,band);
  col+=vec3(.9)*exp(-abs(d)/.0012)*.5;
  return col;
}
@style {"id":"fr-film","label":"Film Gate","desc":"Your clip as projected film: sprocketed strips at the sides, rounded gate corners, a gentle gate weave, warm grade, grain and the odd scratch.","events":[16,8,11,4,19],"weight":"light","params":[["Strip width",0.4],["Weave",0.3],["Grain",0.45],["Warmth",0.5],["Sprockets",1,"toggle"],["Scratches",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();float px=1.5/uRes.y;
  float fi=floor(uTime*24.);
  vec2 wv=(vec2(h11(fi),h11(fi+3.1))-.5)*vec2(.0015,.003)*uP1*4.;
  wv.y+=sin(uTime*.7)*.001*uP1;
  vec2 suv=uv+wv;
  vec3 col=src(suv).rgb;
  // warm print grade with a gentle shoulder
  col=mix(col,pow(max(col,0.),vec3(.95,1.,1.08))*vec3(1.06,1.,.88),uP3);
  col=col/(1.+col*.15);
  col*=1.+(h11(fi*.37)-.5)*.03;
  // grain
  col+=grainN(uv)*mix(0.,.14,uP2)*(.5+luma(col));
  // vertical scratches now and then
  float sx=h11(floor(uTime*6.));float sc=exp(-abs(uv.x-sx)*uRes.x/1.2)*step(.55,h11(floor(uTime*6.)+9.))*uP5;
  col+=vec3(.9)*sc*.35*smoothstep(.3,1.,vnoise(vec2(uv.y*40.,fi)));
  vec2 p=(uv-.5)*A;
  float sw=mix(.04,.12,uP0);
  // gate: picture area with rounded corners
  vec2 gb=vec2(A.x*.5-sw,.5-.012);
  float gd=sdRB(p+wv*A,gb,.025);
  float gate=smoothstep(px,-px,gd);
  // film base outside the gate (dark, with light leaking through sprocket holes)
  vec3 base=vec3(.025,.02,.018);
  float holes=0.;
  if(uP4>.5){
    float hp=.09;float yy=p.y+wv.y+uTime*0.;
    float hy=fract(yy/hp)-.5;float hx=abs(p.x)-(A.x*.5-sw*.5);
    float hd=sdRB(vec2(hx,hy*hp),vec2(sw*.18,hp*.22),.006);
    holes=smoothstep(px,-px,hd)*step(A.x*.5-sw,abs(p.x));}
  vec3 outc=base+vec3(1.,.95,.85)*holes*.85;
  // edge of the frame lines top and bottom
  col=mix(outc,col,gate);
  col+=vec3(1.,.9,.7)*exp(-abs(gd)/.004)*.05;
  return col;
}
@style {"id":"fr-broadcast","label":"Broadcast Safe Frame","desc":"A TV-studio look: fine title-safe corner marks, a centre cross, a pulsing live dot, a running timecode and audio meters that bounce with the music.","events":[11,5,9,10,14],"weight":"medium","params":[["Safe guide",1,"toggle"],["Timecode",1,"toggle"],["Live dot",1,"toggle"],["Meters",1,"toggle"],["Line opacity",0.6],["Accent colour",0.0]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;
  vec3 wl=vec3(1.)*uP4;
  vec3 ac=uP5<.02?vec3(1.,.16,.14):hsv(uP5,.8,1.);
  // title safe (90%) corner marks and action safe (93%) thin outline
  if(uP0>.5){
    vec2 ts=A*.5*.9;vec2 q=abs(p);
    float L=.06;
    float cm=min(sdSeg(q,vec2(ts.x-L,ts.y),ts),sdSeg(q,vec2(ts.x,ts.y-L),ts))-.0012;
    col=mix(col,vec3(1.),smoothstep(px,-px,cm)*uP4);
    float as=abs(sdBox(p,A*.5*.95))-.0006;
    col=mix(col,vec3(1.),smoothstep(px,-px,as)*.35*uP4);
    float cr=min(sdSeg(p,vec2(-.018,0.),vec2(.018,0.)),sdSeg(p,vec2(0.,-.018),vec2(0.,.018)))-.0008;
    col=mix(col,vec3(1.),smoothstep(px,-px,cr)*.6*uP4);
  }
  vec2 tl=vec2(-A.x*.5*.9,.5*.9);
  // live dot (soft pulse, no flashing)
  if(uP2>.5){vec2 dp=tl+vec2(.03,-.04);float d=length(p-dp)-.011;
    float pl=.65+.35*cos(uTime*PI);
    col=mix(col,ac*pl,smoothstep(px,-px,d));col+=ac*exp(-max(d,0.)/.01)*.35*pl;
    // small bars next to the dot (a stylised LIVE tag without letters)
    float tg=sdRB(p-(dp+vec2(.055,0.)),vec2(.035,.011),.004);
    col=mix(col,ac*.9,smoothstep(px,-px,tg)*.9);
    float ln=sdBox(p-(dp+vec2(.055,0.)),vec2(.025,.0018));
    col=mix(col,vec3(1.),smoothstep(px,-px,ln));}
  // timecode HH:MM:SS:FF, top right, seven-segment
  if(uP1>.5){
    float t=uTime;float fr=floor(fract(t)*25.);float ss=mod(floor(t),60.),mn=mod(floor(t/60.),60.),hh=mod(floor(t/3600.),24.);
    float H=.026;vec2 o=vec2(A.x*.5*.9-.012,.5*.9-.04);
    float d=1e3;
    for(int i=0;i<4;i++){float v=i==0?hh:i==1?mn:i==2?ss:fr;
      vec2 c=o-vec2(float(3-i)*H*1.85+H*.62*.5,0.);
      d=min(d,sdNumber((p-c)/H,v,2,.06)*H);
      if(i<3){vec2 cc=c+vec2(H*.62+H*.12,0.);d=min(d,min(length(p-cc-vec2(0.,H*.2)),length(p-cc+vec2(0.,H*.2)))-H*.06);}}
    vec2 bgc=o-vec2(H*3.,0.);float bg=sdRB(p-bgc,vec2(H*3.9,H*.85),.004);
    col=mix(col,col*.35,smoothstep(px,-px,bg)*.8);
    col=mix(col,vec3(1.),smoothstep(px,-px,d));}
  // audio meters on the right edge, bouncing with the beat
  if(uP3>.5){
    for(int i=0;i<2;i++){float fi=float(i);
      float lvl=.45+.4*kick()*(.8+.2*fi)+.1*vnoise(vec2(uTime*8.,fi*5.));lvl=clamp(lvl,0.,.95);
      vec2 mo=vec2(A.x*.5*.9-.012-fi*.016,-.5*.9+.01);
      vec2 q=p-mo;float hgt=.28;
      if(q.x>-.006&&q.x<.006&&q.y>0.&&q.y<hgt){
        float seg=fract(q.y/.012);float segOn=smoothstep(.15,.25,seg)*smoothstep(.95,.85,seg);
        float yv=q.y/hgt;float lit=step(yv,lvl);
        vec3 mc=yv>.85?vec3(1.,.2,.15):yv>.65?vec3(1.,.8,.15):vec3(.2,1.,.4);
        col=mix(col,mix(vec3(.08),mc,lit),segOn*.9);}}
  }
  return col;
}
@style {"id":"fr-card","label":"Rounded Card","desc":"Your clip floats as a rounded card with a soft shadow above a blurred, dimmed copy of itself, like a modern app or keynote layout.","events":[5,14,6,11,4],"weight":"light","params":[["Card size",0.78],["Roundness",0.4],["Backdrop blur",0.7],["Backdrop dim",0.6],["Shadow",0.7],["Edge light",0.55],["Float",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float sz=mix(.55,.95,uP0);
  vec2 off=vec2(0.,.006*sin(uTime*.8))*uP6;
  vec2 b=A*.5*sz;float r=mix(.005,.08,uP1);
  vec2 q=p-off;
  float d=sdRB(q,b,r);
  // backdrop: blurred, dimmed and slightly zoomed copy of the clip
  vec2 buv=(uv-.5)*.92+.5;
  vec3 bg=textureLod(uSrc,buv,mix(2.,6.,uP2)).rgb*(1.-uP3*.75);
  bg*=1.-dot(p,p)*.6*uP3;
  // shadow
  float sd=sdRB(q-vec2(0.,-.02),b,r);
  bg*=1.-exp(-max(sd,0.)/(.02+.04*uP4))*uP4*.8;
  vec2 cuv=(q/sz)/A+.5;
  vec3 card=src(cuv).rgb;
  float inside=smoothstep(px,-px,d);
  vec3 col=mix(bg,card,inside);
  // thin light edge, brighter on the top
  float e=exp(-abs(d)/.0015)*(.5+.5*smoothstep(-b.y,b.y,q.y));
  col+=vec3(1.)*e*.5*uP5;
  return col;
}
@style {"id":"fr-brackets","label":"Corner Brackets","desc":"Sharp L brackets draw into the corners, single, double or rounded, with small tick accents and a soft breathing glow on the beat.","events":[5,10,14,11,6],"weight":"light","params":[["Inset",0.35],["Length",0.45],["Weight",0.35],["Colour",0.55],["Colour amount",0.0],["Style",1,{"steps":["Single","Double","Rounded"]}],["Beat pulse",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;
  vec3 c=mix(vec3(1.),hsv(uP3,.7,1.),uP4);
  float k=kick()*uP6;
  float m=mix(.02,.09,uP0);vec2 b=A*.5-m;
  float L=mix(.04,.18,uP1)*frEase(sinceLaunch()/.7);
  float w=mix(.0015,.006,uP2);
  int st=opt(uP5,3);
  vec2 q=abs(p);
  float d;
  if(st==2){
    d=max(abs(sdRB(p,b,L*.5))-w,max((b.x-L)-q.x,(b.y-L)-q.y));
  }else{
    d=min(sdSeg(q,vec2(b.x-L,b.y),b),sdSeg(q,vec2(b.x,b.y-L),b))-w;
    if(st==1){float g=w*3.+.006;vec2 b2=b-g;float L2=L*.6;
      d=min(d,min(sdSeg(q,vec2(b2.x-L2,b2.y),b2),sdSeg(q,vec2(b2.x,b2.y-L2),b2))-w*.5);}
  }
  float ink=smoothstep(px,-px,d);
  // ticks along the top and bottom between the brackets
  float tk=0.;
  if(L>.01){float cell=.025;float tx=abs(fract(p.x/cell+.5)-.5)*cell;
    tk=smoothstep(px,-px,tx-.0007)*step(b.y-.008,q.y)*step(q.y,b.y)*step(q.x,b.x-L-.02)*step(b.x*.55,q.x)*.5;}
  // small corner dot
  float cd=length(q-(b-vec2(L*.25+.01)))-.003;
  col=mix(col,c,max(ink,max(tk,smoothstep(px,-px,cd)*.8)));
  col+=c*exp(-max(d,0.)/(.006+.01*k))*(.25+.5*k);
  return col;
}
@style {"id":"fr-marquee","label":"Light Bulb Marquee","desc":"A theatre marquee border: a painted panel lined with warm glass bulbs that chase, alternate or twinkle, each with a glowing filament.","events":[17,7,16,4,13],"weight":"medium","params":[["Bulb spacing",0.45],["Inset",0.2],["Pattern",0,{"steps":["Chase","Alternate","Twinkle","All on"]}],["Speed",0.4],["Panel",0,{"steps":["Deep red","Black","Navy","Gold"]}],["Glow",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;
  float sp=mix(.035,.07,uP0);
  float bw=sp*1.1;float m=mix(.005,.05,uP1);
  vec2 bo=A*.5-m;vec2 bc=bo-bw*.5;
  int pk=opt(uP4,4);
  vec3 pc=pk==0?vec3(.32,.03,.04):pk==1?vec3(.02):pk==2?vec3(.02,.04,.14):gold(.45);
  float dOut=sdBox(p,bo),dIn=sdBox(p,bo-bw);
  float panel=smoothstep(px,-px,dOut)*smoothstep(-px,px,dIn);
  vec3 pnl=pc*(.8+.2*vnoise(p*60.))+gold(.8)*exp(-abs(dIn)/.0016)*.6+gold(.8)*exp(-abs(dOut)/.0016)*.5;
  col=mix(col,pnl,panel);
  col*=1.-.4*exp(-max(-dIn,0.)/.02)*(1.-panel)*step(dIn,0.);
  // bulbs along the centre line of the panel
  float L=4.*(bc.x+bc.y);float N=floor(L/sp);
  float s=perim(p,bc,.001);float k=floor(s*N+.5);
  vec2 c=perimPoint(k/N,bc,.001);
  vec2 q=p-c;float r=sp*.26;float d=length(q)-r;
  int pt=opt(uP2,4);float t=uTime*mix(1.,10.,uP3);
  float on;
  if(pt==0)on=mod(k-floor(t),4.)<1.5?1.:.12;
  else if(pt==1)on=mod(k+floor(t*.5),2.)<.5?1.:.12;
  else if(pt==2){float h=h11(k*1.7);on=.15+.85*pow(.5+.5*sin(t*.6*(1.+h)+h*30.),3.);}
  else on=1.;
  vec3 warm=vec3(1.,.82,.5);
  float glass=smoothstep(px,-px,d);
  float sh=1.-length(q-vec2(-r*.3,r*.35))/r;
  vec3 bulb=mix(vec3(.25,.16,.07),warm*1.1,on)*(.6+.5*clamp(sh,0.,1.))+vec3(1.,.95,.85)*exp(-length(q)/(r*.25))*on;
  bulb+=vec3(1.)*exp(-length(q-vec2(-r*.35,r*.4))/(r*.12))*.6;
  col=mix(col,bulb,glass);
  col+=warm*exp(-max(d,0.)/(.008+.02*uP5))*on*(.35+.5*uP5);
  // the socket ring
  col=mix(col,gold(.5),smoothstep(px,-px,abs(d-.002)-.0012)*.7);
  return col;
}
@style {"id":"fr-vine","label":"Floral Vine Border","desc":"Original botanical border: a vine grows round the picture from the top, with leaves on both sides and small five-petal blossoms, fuller in the corners.","events":[4,17,12,8,20],"weight":"medium","params":[["Palette",0,{"steps":["Garden","Blush","White and gold"]}],["Inset",0.3],["Leaf size",0.5],["Blossoms",0.5],["Grow in",1,"toggle"],["Sway",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;
  int pk=opt(uP0,3);
  vec3 stemC=pk==0?vec3(.25,.42,.22):pk==1?vec3(.38,.5,.33):gold(.7);
  vec3 leafC=pk==0?vec3(.35,.62,.3):pk==1?vec3(.55,.72,.5):vec3(.96,.95,.9);
  vec3 flC=pk==0?vec3(1.,.75,.82):pk==1?vec3(1.,.66,.72):vec3(1.);
  vec3 ctrC=pk==2?gold(.8):vec3(1.,.85,.35);
  float m=mix(.03,.08,uP1);vec2 b=A*.5-m;float r=.06;
  float d=sdRB(p,b,r);
  float s=perim(p,b,r);float Lp=4.*(b.x-r)+4.*(b.y-r)+TAU*r;float u=s*Lp;
  float g=uP4>.5?frEase(sinceLaunch()/3.):1.;
  float vis=step(min(s,1.-s),g*.5+.001);
  float sw=sin(uTime*.6+u*3.)*.003*uP5;
  float amp=.012;
  float stem=d-amp*sin(u*22.)-sw;
  float sd=abs(stem)-.0018;
  float ink=smoothstep(px,-px,sd)*vis;
  col=mix(col,stemC,ink);
  // leaves at regular spacing, alternating sides, tilted along the stem
  float sp=.045;float k=floor(u/sp);
  float lsz=mix(.012,.024,uP2);
  float leaves=0.,fl=0.,ctr=0.;
  for(int j=0;j<2;j++){float kk=k+float(j);float uk=kk*sp;
    float sk=mod(kk,2.)<.5?1.:-1.;
    float sv=amp*sin(uk*22.);
    vec2 lq=vec2(u-uk,d-sv-sk*lsz*.9);
    lq=rot(sk*.7)*lq;
    float ld=length(lq*vec2(1.,2.2))-lsz;
    float lvis=step(min(uk/Lp,1.-uk/Lp),g*.5);
    leaves=max(leaves,smoothstep(px,-px,ld)*lvis);
    // blossoms every few leaves (more in the corners)
    vec2 bp=vec2(u-uk,d-sv);
    float hb=h11(kk*3.1);
    vec2 pp=perimPoint(uk/Lp,b,r);float corner=step(.82,abs(pp.x)/b.x)*step(.7,abs(pp.y)/b.y);
    if(hb<mix(.1,.45,uP3)+corner*.5){
      float fr=lsz*(1.1+corner*.6);
      float a=atan(bp.y,bp.x)+hb*6.;float rr=length(bp);
      float pd=rr-fr*(.55+.45*abs(cos(a*2.5)));
      fl=max(fl,smoothstep(px,-px,pd)*lvis);
      ctr=max(ctr,smoothstep(px,-px,rr-fr*.22)*lvis);}
  }
  col=mix(col,leafC*(.85+.15*sin(u*200.)),leaves);
  col=mix(col,flC,fl);col=mix(col,ctrC,ctr);
  // soft shadow under the vine for depth
  col*=1.-.25*exp(-abs(d+.004)/.01)*(1.-max(max(leaves,fl),ink))*step(-.03,d)*step(d,.03);
  return col;
}
@style {"id":"fr-glass","label":"Glass Panel","desc":"A frosted-glass border: the clip behind the frame is softly blurred and tinted, with bright refracted edges and a reflection gliding across the glass.","events":[5,14,6,8,11],"weight":"light","params":[["Width",0.4],["Frost",0.6],["Tint",0.58],["Tint amount",0.25],["Shine",0.5],["Roundness",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 o=src(uv).rgb;
  float bw=mix(.03,.12,uP0);vec2 b=A*.5-bw;float r=mix(.004,.07,uP5);
  float d=sdRB(p,b,r);
  float band=smoothstep(-px,px,d);
  // refraction: push the sample inward near the inner edge
  vec2 n=normalize(p+1e-5)*exp(-d/.02)*.01;
  vec3 fr=textureLod(uSrc,uv-n/A,mix(2.,5.,uP1)).rgb;
  vec3 tint=hsv(uP2,.45,1.);
  vec3 gl=mix(fr*1.15+.04,fr*tint*1.3+.03,uP3);
  float sweep=exp(-pow((p.x+p.y*1.3)-(fract(uTime*.08)*3.2-1.6)*A.x*.5,2.)/.006)*uP4;
  gl+=vec3(1.)*sweep*.35;
  vec3 col=mix(o,gl,band);
  // inner edge: a bright line and a soft inner shadow on the picture
  col+=vec3(1.)*exp(-abs(d)/.0012)*.55;
  col*=1.-(1.-band)*exp(d/.015)*.25;
  // outer edge highlight
  col+=vec3(1.)*exp(-abs(sdBox(p,A*.5-.002))/.0015)*.25;
  return col;
}
@style {"id":"fr-luxe","label":"Double Line Luxe","desc":"Two fine metal lines with stepped Art Deco corners and small diamonds at the middle of each side, over a soft dark vignette: quiet luxury.","events":[7,4,8,5,13],"weight":"light","params":[["Inset",0.35],["Gap",0.4],["Metal",0,{"steps":["Gold","Silver","Rose gold","White"]}],["Corners",0,{"steps":["Stepped","Notched","Round"]}],["Vignette",0.5],["Shimmer",0.4]]}
float frCorner(vec2 q,vec2 b,int cs,float st){
  if(cs==2)return sdRB(q,b,st*1.6);
  float d=sdBox(q,b);
  if(cs==1)return max(d,((q.x+q.y)-(b.x+b.y)+st*1.4)*.7071);
  return max(d,-sdBox(q-b,vec2(st)));
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;
  int mt=opt(uP2,4);int cs=opt(uP3,3);
  float m=mix(.02,.08,uP0);float gap=mix(.006,.03,uP1);
  vec2 b1=A*.5-m,b2=b1-gap;
  col*=1.-smoothstep(-.12,.05,sdBox(p,b2))*uP4*.6;
  vec2 q=abs(p);
  float st=.025;
  float d1=abs(frCorner(q,b1,cs,st))-.0012;
  float d2=abs(frCorner(q,b2,cs,st*.6))-.0008;
  // diamonds in the middle of each side
  float dt=abs(p.x)+abs(abs(p.y)-(b1.y-gap*.5))-gap*1.;
  float dl=abs(p.y)+abs(abs(p.x)-(b1.x-gap*.5))-gap*1.;
  float dm=min(dt,dl);
  float ink=smoothstep(px,-px,min(min(d1,d2),dm));
  float s=perim(p,b1,.01);
  float sh=exp(-pow(abs(fract(s*2.-uTime*.05)-.5)*10.,2.))*uP5;
  vec3 mc=mt==3?vec3(.95):frMetal(mt==1?1:mt==2?2:0,.7+.3*sh);
  col=mix(col,mc+vec3(1.)*sh*.3,ink);
  col+=mc*exp(-max(min(d1,dm),0.)/.006)*.12;
  return col;
}
@style {"id":"fr-split","label":"Split Screen Frame","desc":"One clip shown as two, three or four framed panels, each a different crop like a multi-camera wall, split by thin glowing gutters.","events":[11,5,10,9,14],"weight":"medium","params":[["Layout",0,{"steps":["Two side by side","Three across","Four grid","Main and two"]}],["Gutter",0.35],["Line colour",0.55],["Zoom variety",0.5],["Roundness",0.25],["Line glow",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  int ly=opt(uP0,4);
  float g=mix(.004,.03,uP1);float rr=mix(0.,.03,uP4);
  // panel rectangles: centre c, half size h
  vec2 c=vec2(0.),h=A*.5;float id=0.;
  if(ly==0){float w=A.x*.5;id=step(0.,p.x);c=vec2((id-.5)*w,0.);h=vec2(w*.5,.5);}
  else if(ly==1){float w=A.x/3.;id=clamp(floor((p.x+A.x*.5)/w),0.,2.);c=vec2(-A.x*.5+(id+.5)*w,0.);h=vec2(w*.5,.5);}
  else if(ly==2){vec2 s=step(0.,p);id=s.x+2.*s.y;c=(s-.5)*A*.5;h=A*.25;}
  else{float wm=A.x*.66;if(p.x<-A.x*.5+wm){c=vec2(-A.x*.5+wm*.5,0.);h=vec2(wm*.5,.5);id=0.;}
       else{float ws=A.x-wm;float s=step(0.,p.y);id=1.+s;c=vec2(A.x*.5-ws*.5,(s-.5)*.5);h=vec2(ws*.5,.25);}}
  vec2 hi=h-g*.5;
  vec2 q=p-c;
  float d=sdRB(q,hi,rr);
  // each panel shows a different crop of the clip: wide, tight, offset
  float z=1.+uP3*(id==0.?0.:mix(.4,1.2,h11(id*3.7)));
  vec2 focus=vec2(0.,.08)*(id==0.?0.:1.);
  vec2 cuv=hi.x/hi.y<A.x?vec2(q.x/(2.*hi.y)/A.x,q.y/(2.*hi.y)):vec2(q.x/(2.*hi.x),q.y/(2.*hi.x)*A.x);
  cuv=cuv/z+.5+focus;
  vec3 pic=textureLod(uSrc,clamp(cuv,0.,1.),0.).rgb;
  vec3 lc=hsv(uP2,.6,1.);
  float inside=smoothstep(px,-px,d);
  vec3 col=mix(vec3(.01),pic,inside);
  col+=lc*(exp(-abs(d)/.0015)*.7+exp(-abs(d)/.01)*.25*uP5);
  return col;
}

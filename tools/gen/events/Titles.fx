@family {"family":"Titles","fid":"IETT","name":"IM Titles","kind":"effect","group":"Titles & Text","desc":"IMMINENCE: titles drawn over your clip from the word you type: lower thirds, gold name plates, big reveals, neon, chrome, typewriter, tickers, stamps and spotlights."}
@common
// ---------------- Titles helpers (tt*) ----------------
// mip level that matches the screen size of a word box of height h (no shimmer), plus extra blur
float ttLod(float h){return max(log2(512./max(h*uRes.y,1.)),0.);}
// the typed word in a box centred at c, height h (width 4h), blurred by lod levels above the matching one
float ttW(vec2 p,vec2 c,float h,float blur){
  vec2 tp=vec2((p.x-c.x)/(h*4.)+.5,(p.y-c.y)/h+.5);
  vec2 e=step(vec2(0.),tp)*step(tp,vec2(1.));
  float b=ttLod(h);float lod=blur>0.?max(b+min(blur,1.),blur):b;
  // blurred copies fade out before the edge of the word's box, so no box ever shows
  float win=blur>0.?smoothstep(0.,.14,tp.y)*smoothstep(1.,.86,tp.y)*smoothstep(0.,.04,tp.x)*smoothstep(1.,.96,tp.x):1.;
  return textureLod(uText,tp,min(lod,6.)).r*e.x*e.y*win;
}
// the same word, repeating sideways (tp.x wraps): for tickers and stacked rows; x0/x1 crop the word's own extent
float ttWRep(vec2 p,float yc,float h,float x0,float x1,float gap,float blur){
  float tw=(x1-x0)+gap;float u=p.x/(h*4.)/tw;float fx=fract(u)*tw;
  vec2 tp=vec2(x0-gap*.5+fx,(p.y-yc)/h+.5);
  float iny=step(0.,tp.y)*step(tp.y,1.);
  float b=ttLod(h);float lod=blur>0.?max(b+min(blur,1.),blur):b;
  float win=blur>0.?smoothstep(0.,.14,tp.y)*smoothstep(1.,.86,tp.y):1.;
  return textureLod(uText,tp,min(lod,6.)).r*iny*win;
}
// left and right edge of the typed word inside its box (0..1 of the box width), measured from a small mip level
vec2 ttExt(){
  float l=1.,r=0.;
  for(int i=0;i<32;i++){float x=(float(i)+.5)/32.;float v=textureLod(uText,vec2(x,.5),6.).r;
    if(v>.004){l=min(l,x-.4/32.);r=max(r,x+.4/32.);}}
  if(r<l){l=.45;r=.55;}
  return vec2(l,r);
}
float ttEase(float x){x=clamp(x,0.,1.);return 1.-pow(1.-x,3.);}
float ttEaseIO(float x){x=clamp(x,0.,1.);return x*x*(3.-2.*x);}
// a time that restarts with the clip, or every n bars (n<=0: only once)
float ttClock(float bars){
  if(bars<=0.)return sinceLaunch();
  return mod(uBeats,bars*4.)*secPerBeat();
}
// the word's outline from a blurred copy: 1 on the edge, 0 away from it
float ttEdge(float s,float w){return exp(-pow((s-.5)/max(w,1e-3),2.));}
@style {"id":"tt-lower","label":"Lower Third Bar","desc":"A clean lower third: an accent bar grows, a frosted dark plate slides out and your word slides in, sized to fit the word.","events":[5,11,6,14,7,4],"weight":"medium","params":[["Position",0,{"steps":["Left","Centre","Right"]}],["Size",0.55],["Height",0.15],["Accent colour",0.58],["Plate",0.7],["Accent",0,{"steps":["Side bar","Underline","Pill"]}],["Animate in",1,"toggle"],["Replay",0,{"steps":["Once","Every 8 bars","Every 16 bars"]}]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 clip=src(uv).rgb;
  float h=mix(.08,.22,uP1);float cap=h*.36;
  vec2 ex=ttExt();float ww=(ex.y-ex.x)*4.*h;
  float pad=cap*.9;float pw=ww+pad*2.;float ph=cap*1.25;
  int pos=opt(uP0,3);int acc=opt(uP5,3);
  float y=-.5+mix(.07,.45,uP2)+ph;
  float xL=pos==0?-A.x*.5+A.x*.07:pos==1?-pw*.5:A.x*.5-A.x*.07-pw;
  float rp=opt(uP7,3)==0?0.:opt(uP7,3)==1?8.:16.;
  float t=uP6>.5?ttClock(rp):9.;
  float a1=ttEase(t/.3),a2=ttEase((t-.15)/.45),a3=ttEase((t-.35)/.5);
  vec3 ac=hsv(uP3,.75,1.);
  vec2 pc=vec2(xL+pw*.5,y);
  // plate grows out from the left (or from the centre)
  float grow=pos==1?abs(p.x-pc.x)-pw*.5*a2:(p.x-xL)-pw*a2;
  float pd=max(sdRB(p-pc,vec2(pw*.5,ph),acc==2?ph:ph*.08),grow);
  float plate=smoothstep(px,-px,pd);
  vec3 frost=textureLod(uSrc,uv,4.5).rgb;
  float gy=clamp((p.y-y)/ph*.5+.5,0.,1.);
  vec3 pcol=mix(frost*.45,vec3(.07,.08,.1),.6)*mix(.75,1.25,gy);
  vec3 col=mix(clip,pcol,plate*uP4);
  col+=vec3(1.)*exp(-abs(pd)/.0012)*.12*a2*uP4;
  col*=1.-(1.-plate)*exp(-max(pd,0.)/.03)*.35*uP4*a2;// soft shadow round the plate
  // the accent
  float ad=1e3;
  if(acc==0)ad=sdBox(p-vec2(xL-.008,y),vec2(.006,ph*a1));
  else if(acc==1)ad=max(sdBox(p-vec2(pc.x,y-ph-.008),vec2(pw*.5,.0035)),grow);
  else ad=max(abs(sdRB(p-pc,vec2(pw*.5,ph),ph))-.0025,grow);
  float am=smoothstep(px,-px,ad)*(acc==0?1.:a2);
  col=mix(col,ac,am)+ac*exp(-max(ad,0.)/.012)*.35*(acc==0?a1:a2);
  // the word slides in, clipped by the plate
  float sl=(1.-a3)*cap*2.;
  vec2 tc=vec2(xL+pad-(ex.x-.5)*4.*h-sl,y+cap*.02);
  float sh=ttW(p-vec2(.003,-.004),tc,h,1.5);
  float w=ttW(p,tc,h,0.)*a3;
  float clipm=pos==1?1.:step(xL,p.x);
  col=mix(col,vec3(0.),sh*.5*a3*clipm);
  col=mix(col,vec3(1.),w*clipm*plate);
  return col;
}
@style {"id":"tt-gold","label":"Name Plate Gold","desc":"Your word in polished gold with a moving shine, framed by fine gold rules with diamond tips on a soft dark band; elegant for galas and weddings.","events":[7,4,17,5,13],"weight":"medium","params":[["Height",0.22],["Size",0.5],["Shine",0.6],["Backing",0.6],["Rules",1,"toggle"],["Animate in",1,"toggle"],["Metal",0,{"steps":["Yellow gold","Rose gold","Silver"]}]]}
vec3 ttMet(int m,float t){if(m==1)return mix(vec3(.4,.17,.12),vec3(1.,.8,.7),t)+vec3(.15,.08,.05)*smoothstep(.8,1.,t);if(m==2)return mix(vec3(.3,.32,.36),vec3(1.),t);return gold(t);}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;int m=opt(uP6,3);
  float h=mix(.08,.24,uP1);float cap=h*.36;
  float y=-.5+mix(.08,.6,uP0)+cap;
  vec2 ex=ttExt();float ww=(ex.y-ex.x)*4.*h;
  vec2 tc=vec2(-(ex.x+ex.y-1.)*2.*h,y);
  float t=uP5>.5?sinceLaunch():9.;
  float a0=ttEase(t/.8),a1=ttEase((t-.3)/.9);
  // soft dark band for reading
  float band=exp(-pow((p.y-y)/(cap*2.4),2.))*uP3*a0;
  col*=1.-.7*band*exp(-pow(p.x/(ww*.9+.2),2.));
  // rules and diamonds left and right of the word
  if(uP4>.5){
    float gx=ww*.5+cap*.9;float L=mix(0.,cap*5.,a0);
    float rx=abs(p.x);float rd=sdSeg(vec2(rx,p.y),vec2(gx,y),vec2(gx+L,y));
    float rl=smoothstep(px*.7,-px*.7,rd-.0012)*(1.-smoothstep(gx+L*.6,gx+L,rx)*.7);
    vec2 dq=vec2(rx-(gx+L+cap*.25),p.y-y);float dd=(abs(dq.x)+abs(dq.y))-cap*.16;
    float dm=smoothstep(px,-px,dd)*a0;
    vec2 dq2=vec2(rx-(gx-cap*.0),p.y-y);float dd2=(abs(dq2.x)+abs(dq2.y))-cap*.08;
    col=mix(col,ttMet(m,.85),max(rl,max(dm,smoothstep(px,-px,dd2)*a0)));
    col+=ttMet(m,.7)*exp(-max(min(rd,dd),0.)/.006)*.2*a0;
  }
  // the word: vertical gold gradient, bevel from a blurred copy, travelling shine
  float w=ttW(p,tc,h,0.);
  float wb=ttW(p+vec2(0.,cap*.05),tc,h,1.6);
  float wb2=ttW(p-vec2(0.,cap*.05),tc,h,1.6);
  float ny=wb-wb2;
  float gy=(p.y-y)/cap;
  float sh=exp(-pow((p.x-p.y*.5)-(fract(t*.12)*2.6-1.3)*max(ww,.3),2.)/(.0015+cap*cap*.4))*uP2;
  float tg=clamp(.55+gy*.25+ny*1.8+sh*.6,0.,1.);
  vec3 gc=ttMet(m,tg)+vec3(1.,.95,.85)*sh*.6;
  // reveal: soft wipe from the centre outward
  float rv=smoothstep(ww*.5*a1+cap*.5,ww*.5*a1-cap*.5,abs(p.x));
  float shadow=ttW(p-vec2(.002,-.003),tc,h,1.)*rv;
  col=mix(col,vec3(0.),shadow*.55);
  col=mix(col,gc,w*rv);
  col+=ttMet(m,.8)*ttW(p,tc,h,3.)*.18*rv;
  return col;
}
@style {"id":"tt-reveal","label":"Big Title Reveal","desc":"A line of light opens across the screen and the big word unfolds from it, going from soft to sharp with a flare; replays on bar phrases if you like.","events":[6,7,5,11,15,14],"weight":"medium","params":[["Size",0.6],["Replay",0,{"steps":["Once","Every 4 bars","Every 8 bars","Every 16 bars"]}],["Speed",0.5],["Dim clip",0.4],["Colour",0.1],["Colour amount",0.0],["Flare",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 clip=src(uv).rgb;
  int rp=opt(uP1,4);float bars=rp==0?0.:rp==1?4.:rp==2?8.:16.;
  float t=ttClock(bars)*mix(.6,1.8,uP2);
  float h=mix(.2,.56,uP0);float cap=h*.36;
  vec3 tc=mix(vec3(1.),hsv(uP4,.6,1.),uP5);
  float aL=ttEase(t/.5);            // light line opens
  float aO=ttEaseIO((t-.35)/.7);    // word opens vertically from the line
  float aS=ttEase((t-.5)/.9);       // soft to sharp
  float fade=1.;
  float dim=uP3*ttEase(t/.6);
  vec3 col=clip*(1.-dim*.75*exp(-p.y*p.y*4.));
  // the light line
  float lw=A.x*.5*aL;
  float line=exp(-abs(p.y)/(.002+.004*(1.-aO)))*smoothstep(lw,lw*.6,abs(p.x))*(1.-aO*.85);
  col+=tc*line*1.5;
  // word: unfolds from the line (vertical squash) and sharpens
  float sy=max(aO,.02);
  vec2 q=vec2(p.x/mix(1.08,1.,aS),p.y/sy);
  float blur=(1.-aS)*3.;
  float w=ttW(q,vec2(0.),h,blur);
  float glw=ttW(q,vec2(0.),h,4.);
  col=mix(col,tc,clamp(w*smoothstep(0.,.15,aO)*1.1,0.,1.));
  col+=tc*glw*.35*(1.-aS*.6)*aO;
  // flare at the centre of the line while it opens
  float fl=exp(-length(p*vec2(.25,3.))*12.)*(1.-aO*.7)*aL*uP6;
  float streak=exp(-abs(p.y)*90.)*exp(-abs(p.x)*1.5)*(.3+.7*(1.-aS))*uP6*aL;
  col+=mix(tc,vec3(.7,.85,1.),.4)*(fl+streak*.6);
  return col;
}
@style {"id":"tt-pop","label":"Kinetic Pop","desc":"Pop-art word with stacked colour shadows that bounces and tilts on the beat, flipping its lean every bar.","events":[17,3,6,15,2],"weight":"light","params":[["Size",0.55],["Bounce",0.6],["Tilt",0.5],["Depth",0.5],["Palette",0,{"steps":["Candy","Sunset","Electric","Mono"]}],["Dim clip",0.25]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb*(1.-.6*uP5);
  int pl=opt(uP4,4);
  vec3 c0,c1,c2;
  if(pl==0){c0=vec3(1.);c1=vec3(1.,.25,.6);c2=vec3(.2,.8,1.);}
  else if(pl==1){c0=vec3(1.,.95,.8);c1=vec3(1.,.45,.1);c2=vec3(.75,.1,.35);}
  else if(pl==2){c0=vec3(.9,1.,.2);c1=vec3(.1,.9,1.);c2=vec3(.5,.15,1.);}
  else{c0=vec3(1.);c1=vec3(.55);c2=vec3(.22);}
  float k=kick();float ph=uBeat;
  float bounce=1.+uP1*.18*exp(-ph*7.)*cos(ph*14.);
  float lean=(mod(bindex(4.),2.)<.5?1.:-1.)*uP2*.12;
  float tilt=lean*(1.-.5*exp(-bphase(4.)*4.*3.));
  float h=mix(.16,.45,uP0)*bounce;
  vec2 q=rot(tilt)*p;
  q.x*=1.+.15*uP2*sin(bphase(4.)*TAU)*.2;
  vec2 dd=vec2(1.,-1.)*mix(.004,.02,uP3)*(1.+k*.6*uP1);
  float s2=ttW(q-dd*2.,vec2(0.),h,0.);
  float s1=ttW(q-dd,vec2(0.),h,0.);
  float w=ttW(q,vec2(0.),h,0.);
  // halftone dots inside the deepest shadow
  vec2 g=fract(p*uRes.y/7.)-.5;float dots=smoothstep(.35,.25,length(g));
  col=mix(col,c2*mix(.75,1.,dots),s2);
  col=mix(col,c1,s1);
  col=mix(col,c0,w);
  // outline on the front layer
  float e=ttEdge(ttW(q,vec2(0.),h,1.),.18)*(1.-w*.6);
  col=mix(col,vec3(.05),e*.5*step(.5,float(pl!=3)));
  return col;
}
@style {"id":"tt-neon","label":"Neon Sign Word","desc":"Your word as bent neon tubing: a white-hot core, coloured glass and a halo that washes the scene; ignites softly when launched and hums gently.","events":[17,3,6,15,1],"weight":"medium","params":[["Size",0.5],["Neon colour",0,{"steps":["Hot pink","Cyan","Lime","Amber","Violet","Warm white"]}],["Glow",0.6],["Tube width",0.45],["Wall tint",0.45],["Ignite on launch",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 clip=src(uv).rgb;
  int k=opt(uP1,6);
  vec3 c=k==0?vec3(1.,.18,.62):k==1?vec3(.1,.85,1.):k==2?vec3(.55,1.,.2):k==3?vec3(1.,.6,.1):k==4?vec3(.62,.3,1.):vec3(1.,.85,.62);
  float h=mix(.2,.52,uP0);
  float t=sinceLaunch();
  float ig=uP5>.5?smoothstep(0.,.25,t)*(1.-.5*exp(-pow((t-.4)/.07,2.)))*smoothstep(0.,.6,t+.3):1.;
  float hum=1.+.03*sin(uTime*7.)+.02*sin(uTime*2.3);
  float s=ttW(p,vec2(0.),h,mix(2.6,3.6,uP3));
  float fill=ttW(p,vec2(0.),h,0.);
  float tube=ttEdge(s,mix(.13,.2,uP3));
  float coreL=ttEdge(s,.05);
  float halo=(ttW(p,vec2(0.),h,4.)*.8+ttW(p,vec2(0.),h,5.5)*1.1)*(1.-fill*.8);
  vec3 col=clip*(1.-.55*uP4*ig);
  col+=c*halo*(.45+.8*uP2)*ig*(.35+.6*uP4);
  col=mix(col,vec3(.05),tube*(1.-ig)*.6);
  col+=(c*tube*1.1+vec3(1.,.97,.95)*coreL*.9)*ig*hum;
  col+=c*ttEdge(ttW(p,vec2(0.),h,4.2),.25)*.35*uP2*ig*hum;
  return col;
}
@style {"id":"tt-type","label":"Typewriter Wipe","desc":"The word types itself on letter by letter behind a blinking caret, in clean white, terminal green or amber, then holds and starts again.","events":[5,14,6,11,19],"weight":"medium","params":[["Size",0.45],["Type speed",0.45],["Colour",0,{"steps":["White","Terminal green","Amber"]}],["Hold",0.5],["Caret",1,"toggle"],["Dim clip",0.3],["Height",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  int cm=opt(uP2,3);
  vec3 c=cm==0?vec3(1.):cm==1?vec3(.35,1.,.5):vec3(1.,.72,.25);
  vec3 col=src(uv).rgb*(1.-.6*uP5);
  float h=mix(.12,.35,uP0);float cap=h*.36;
  float y=mix(-.35,.35,uP6);
  vec2 ex=ttExt();float ww=(ex.y-ex.x)*4.*h;
  vec2 tc=vec2(-(ex.x+ex.y-1.)*2.*h,y);
  float xl=-ww*.5,xr=ww*.5;
  float cw=cap*1.25;float N=max(floor(ww/cw+.5),1.);
  float cps=mix(3.,20.,uP1);
  float hold=mix(.5,6.,uP3);
  float per=N/cps+hold+.4;
  float t=mod(sinceLaunch(),per);
  float kf=t*cps;float k=min(floor(kf),N);
  float xs=xl+(xr-xl)*k/N;
  float soft=cw*.25;
  // the column being typed fades in quickly
  float xs2=xl+(xr-xl)*min(k+1.,N)/N;
  float typing=ttEase(fract(kf)*2.)*step(k,N-1.);
  float rev2=smoothstep(xs+soft,xs-soft,p.x)+step(xs,p.x)*smoothstep(xs2+soft,xs2-soft,p.x)*typing;
  float rev=clamp(rev2,0.,1.);
  float w=ttW(p,tc,h,0.)*rev;
  float gl=ttW(p,tc,h,2.5)*rev;
  col=mix(col,c,w)+c*gl*(cm==0?.15:.35);
  // scanlines on the terminal colours
  if(cm>0)col-=c*w*.25*(.5+.5*sin(uv.y*uRes.y*1.6));
  // caret: a block after the last letter, blinking twice a second
  if(uP4>.5){float cx=k>=N?xr+cw*.3:xs2;float blink=k>=N?step(.5,fract(t*1.6)):1.;
    float cd=sdBox(p-vec2(cx+cw*.12,y-cap*.05),vec2(cw*.09,cap*1.05));
    col=mix(col,c,smoothstep(px,-px,cd)*blink);col+=c*exp(-max(cd,0.)/.01)*.3*blink;}
  return col;
}
@style {"id":"tt-glow","label":"Word Glow Pulse","desc":"A soft, deep bloom around your word that breathes with the beat and slowly drifts in colour, the scene dimmed just enough behind it.","events":[4,7,17,12,1],"weight":"light","params":[["Size",0.5],["Glow",0.6],["Beat pulse",0.5],["Colour",0.78],["Colour drift",0.3],["Dim clip",0.35]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float h=mix(.2,.52,uP0);
  float k=kick()*uP2;
  float br=.5+.5*sin(uTime*1.3);
  vec3 c=hsv(uP3+uP4*.15*sin(uTime*.2),.65,1.);
  vec3 c2=hsv(uP3+.08+uP4*.15*sin(uTime*.2+1.),.5,1.);
  float w=ttW(p,vec2(0.),h,0.);
  float g1=ttW(p,vec2(0.),h,2.),g2=ttW(p,vec2(0.),h,4.),g3=ttW(p,vec2(0.),h,6.);
  vec3 col=src(uv).rgb*(1.-uP5*.7*(g3*.6+.4));
  float gl=(g1*.5+g2*.8+g3*1.1)*uP1*(.7+.3*br+.6*k);
  col+=c*gl*.7+c2*g3*uP1*.35;
  col=mix(col,mix(vec3(1.),c,.15),w);
  col+=vec3(1.)*w*k*.15;
  return col;
}
@style {"id":"tt-stack","label":"Stacked Repeat","desc":"Rows of your word fill the screen like a poster, outlined rows sliding in opposite directions around one solid coloured row.","events":[6,15,8,3,14],"weight":"medium","params":[["Rows",2,{"ints":[3,9]}],["Speed",0.3],["Outline weight",0.45],["Colour",0.02],["Opacity",0.8],["Dim clip",0.5],["Beat step",0,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,3.,9.);
  float rh=1./n;float h=rh*1.25;
  float ri=floor((p.y+.5)/rh);float yc=-.5+(ri+.5)*rh;
  float mid=floor(n*.5);
  vec2 ex=ttExt();
  float dir=mod(ri,2.)<.5?1.:-1.;
  float tt=uP6>.5?(bindex(1.)+ttEase(bphase(1.)*3.)):uTime*1.2;
  float off=tt*mix(.02,.18,uP1)*dir*(ri==mid?.0:1.);
  vec2 q=vec2(p.x+off+ri*.37,p.y);
  float s=ttWRep(q,yc,h,ex.x,ex.y,.08,0.);
  float sb=ttWRep(q,yc,h,ex.x,ex.y,.08,mix(.8,2.,uP2));
  vec3 c=hsv(uP3,.85,1.);
  vec3 col=src(uv).rgb*(1.-uP5*.8);
  float outl=ttEdge(sb,mix(.08,.16,uP2));
  vec3 ov=ri==mid?c:vec3(1.);
  float a=ri==mid?s:outl*.9;
  col=mix(col,ov,a*uP4);
  if(ri==mid)col+=c*ttWRep(q,yc,h,ex.x,ex.y,.08,3.)*.3*uP4;
  return col;
}
@style {"id":"tt-ticker","label":"Outline Scroll Ticker","desc":"A broadcast-style band with your word scrolling past, solid and outlined in turn with small diamonds between, accent lines and soft fades at the ends.","events":[9,11,5,14,13,10],"weight":"medium","params":[["Position",0,{"steps":["Bottom","Top","Middle"]}],["Band height",0.4],["Speed",0.4],["Accent colour",0.55],["Backing",0.75],["Direction",0,{"steps":["Left","Right"]}]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  vec3 col=src(uv).rgb;
  int pos=opt(uP0,3);
  float bh=mix(.035,.1,uP1);
  float y=pos==0?-.5+bh+.04:pos==1?.5-bh-.04:0.;
  float d=abs(p.y-y)-bh;
  float band=smoothstep(px,-px,d);
  vec3 ac=hsv(uP3,.75,1.);
  col=mix(col,mix(col*.25,vec3(.02,.02,.03),.6),band*uP4);
  float ln=smoothstep(px,-px,abs(abs(p.y-y)-bh)-.0018);
  col=mix(col,ac,ln);
  col+=ac*exp(-abs(abs(p.y-y)-bh)/.01)*.2;
  vec2 ex=ttExt();
  float h=bh*2.4;
  float dir=opt(uP5,2)==0?1.:-1.;
  float sp=uTime*mix(.05,.4,uP2)*dir;
  float gap=.12;
  vec2 q=vec2(p.x+sp,p.y);
  float tw=(ex.y-ex.x)+gap;float u=q.x/(h*4.)/tw;float idx=floor(u);
  float s=ttWRep(q,y,h,ex.x,ex.y,gap,0.);
  float sb=ttWRep(q,y,h,ex.x,ex.y,gap,1.4);
  float solid=mod(idx,2.)<.5?1.:0.;
  float a=solid>.5?s:ttEdge(sb,.12);
  // diamond between words
  float cxw=(idx+1.)*tw*h*4.;float dq=abs(q.x-cxw+gap*.0)+abs(p.y-y);
  float dmd=smoothstep(px,-px,dq-bh*.18);
  float fadeE=smoothstep(A.x*.5,A.x*.5-.15,abs(p.x));
  col=mix(col,solid>.5?vec3(1.):mix(vec3(1.),ac,.3),a*band*fadeE);
  col=mix(col,ac,dmd*band*fadeE);
  return col;
}
@style {"id":"tt-chrome","label":"Chrome Title","desc":"A big polished-chrome word with bevelled edges reflecting a sky and horizon, a sweeping highlight and a sparkle on the edge.","events":[6,3,9,10,1],"weight":"medium","params":[["Size",0.55],["Shine sweep",0.6],["Metal",0,{"steps":["Chrome","Gold chrome","Blue steel","Rose"]}],["Bevel",0.5],["Dim clip",0.3],["Sparkle",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 col=src(uv).rgb*(1.-uP4*.7);
  float h=mix(.2,.52,uP0);float cap=h*.36;
  int m=opt(uP2,4);
  vec3 sky=m==0?vec3(.85,.92,1.):m==1?vec3(1.,.92,.65):m==2?vec3(.55,.75,1.):vec3(1.,.82,.8);
  vec3 grd=m==0?vec3(.35,.3,.28):m==1?vec3(.45,.28,.08):m==2?vec3(.1,.15,.3):vec3(.4,.2,.2);
  float w=ttW(p,vec2(0.),h,0.);
  float bl=mix(1.2,2.6,uP3);
  float e=cap*.08;
  float sx=ttW(p+vec2(e,0.),vec2(0.),h,bl)-ttW(p-vec2(e,0.),vec2(0.),h,bl);
  float sy=ttW(p+vec2(0.,e),vec2(0.),h,bl)-ttW(p-vec2(0.,e),vec2(0.),h,bl);
  vec3 n=normalize(vec3(-sx,-sy,.5));
  // reflection: bright sky above a crisp horizon a little below the middle, darker warm ground under it
  vec3 r=reflect(vec3(0.,0.,-1.),n);
  float ry=(p.y/cap)*.85+r.y*1.4+.12;
  vec3 env=ry>0.?mix(sky*.75,vec3(1.),smoothstep(0.,1.,ry)):mix(grd*1.4,grd*.55+sky*.25,smoothstep(0.,-1.,ry));
  env=mix(grd*.25,env,smoothstep(0.,.05,abs(ry)));
  float sweep=exp(-pow((p.x+p.y*.6)-(fract(uTime*.15)*3.-1.5)*A.x*.5,2.)/.004)*uP1;
  env+=vec3(1.)*(sweep+pow(max(r.x*.6+r.y*.8,0.),12.)*.6);
  float edge=ttEdge(ttW(p,vec2(0.),h,1.),.2)*.5;
  col=mix(col,vec3(0.),clamp(ttW(p,vec2(0.),h,2.5)*1.6,0.,1.)*.75);
  col=mix(col,env*(1.-edge*.6),w);
  if(uP5>.5){float tt=uTime*.4;float ci=floor(tt);vec2 hh=h22(vec2(ci,3.));
    vec2 sp=vec2((hh.x-.5)*A.x*.6,(hh.y-.5)*cap*1.6);
    float near=ttW(sp,vec2(0.),h,1.);
    vec2 d=abs(p-sp)/(cap*.6);float spk=exp(-length(d)*8.)+exp(-d.x*d.y*400.-(d.x+d.y)*3.)*.8;
    col+=vec3(1.)*spk*sin(fract(tt)*PI)*smoothstep(.1,.5,near);}
  return col;
}
@style {"id":"tt-stamp","label":"Center Stamp","desc":"Your word slams onto the picture like an ink stamp in a double box, slightly tilted with a rough ink texture, a jolt and a dust ring.","events":[9,17,6,15,10],"weight":"medium","params":[["Size",0.5],["Ink",0,{"steps":["Red","White","Black","Gold"]}],["Angle",0.35],["Roughness",0.5],["Repeat",1,{"steps":["On launch","Every bar","Every 4 bars","Every 8 bars"]}],["Shake",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();
  int rp=opt(uP4,4);
  float t=rp==0?sinceLaunch():rp==1?bphase(4.)*4.*secPerBeat():rp==2?bphase(16.)*16.*secPerBeat():bphase(32.)*32.*secPerBeat();
  float slam=clamp(t/.14,0.,1.);slam=slam*slam;
  float hit=exp(-max(t-.14,0.)*7.)*step(.14,t);
  vec2 sh=(vec2(h11(floor(uTime*40.)),h11(floor(uTime*40.)+7.))-.5)*.02*uP5*hit;
  vec2 p=(uv-.5)*A+sh;
  vec3 col=src(uv+sh/A).rgb;
  int ik=opt(uP1,4);
  vec3 ink=ik==0?vec3(.86,.1,.12):ik==1?vec3(.97):ik==2?vec3(.03):gold(.75);
  float ang=(uP2-.5)*.5;
  float sc=mix(2.6,1.,slam);
  vec2 q=rot(ang)*p/sc;
  float h=mix(.14,.4,uP0);float cap=h*.36;
  vec2 ex=ttExt();float ww=(ex.y-ex.x)*4.*h;
  vec2 tc=vec2(-(ex.x+ex.y-1.)*2.*h,0.);
  float blur=(1.-slam)*2.5;
  float w=ttW(q,tc,h,blur);
  float px=1.5/uRes.y/sc;
  vec2 bb=vec2(ww*.5+cap*.7,cap*1.7);
  float b1=abs(sdRB(q,bb,cap*.15))-cap*.09;
  float b2=abs(sdRB(q,bb+cap*.32,cap*.22))-cap*.035;
  float frame=smoothstep(px,-px,min(b1,b2));
  // rough ink: holes and speckle so it reads as a stamp
  float n=fbm(q*38.+7.)*.6+vnoise(q*160.)*.4;
  float rough=smoothstep(.32*uP3,.32*uP3+.12,n);
  float a=clamp(w+frame,0.,1.)*mix(1.,rough,uP3*.9)*slam*mix(.85,1.,slam);
  col=mix(col,ink,a*.95);
  // dust ring at the moment it lands
  float dr=length(p)-(.12+.6*(1.-exp(-max(t-.14,0.)*5.)));
  col+=vec3(.9,.85,.8)*exp(-abs(dr)/.02)*hit*.25*fbm(p*12.);
  return col;
}
@style {"id":"tt-spot","label":"Spotlight Word","desc":"The scene drops into darkness and a soft spotlight sweeps across your big word, then opens to light it fully; replays on bar phrases.","events":[7,16,4,6,13],"weight":"medium","params":[["Size",0.55],["Darkness",0.7],["Spot size",0.5],["Replay",1,{"steps":["Every 4 bars","Every 8 bars","Every 16 bars","Once"]}],["Warmth",0.4],["Haze",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 clip=src(uv).rgb;
  int rp=opt(uP3,4);float bars=rp==0?4.:rp==1?8.:rp==2?16.:0.;
  float t=ttClock(bars);
  float h=mix(.2,.52,uP0);
  vec2 ex=ttExt();float ww=(ex.y-ex.x)*4.*h;
  vec2 tc=vec2(-(ex.x+ex.y-1.)*2.*h,0.);
  float sweepT=2.4;
  float s=clamp(t/sweepT,0.,1.);
  float x=mix(-ww*.55,ww*.55,ttEaseIO(s));
  vec2 sp=vec2(x,.03*sin(t*2.));
  float open=ttEaseIO((t-sweepT)/1.);
  sp.x=mix(sp.x,0.,open);
  float R=mix(.08,.2,uP2)*mix(1.,max(ww*.62,.5)/mix(.08,.2,uP2),open);
  vec2 d=(p-sp)*vec2(1.,1.25);
  float spot=smoothstep(R,R*.75,length(d));
  vec3 lc=mix(vec3(.9,.95,1.),vec3(1.,.85,.65),uP4);
  float haze=fbm(p*4.+vec2(uTime*.05,0.))*uP5;
  vec3 col=clip*mix(1.-uP1*.92,1.1,spot);
  col+=lc*spot*(.08+.12*haze);
  col+=lc*exp(-length(d)/(R*1.6))*.06;
  float w=ttW(p,tc,h,0.);
  float lit=mix(.06,1.,spot);
  col=mix(col,lc*lit,w);
  col+=lc*ttW(p,tc,h,3.)*spot*.2;
  return col;
}

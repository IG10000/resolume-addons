@family {"family":"Runway","fid":"IERW","name":"IM Runway","kind":"effect","group":"Fashion","desc":"IMMINENCE: fashion-show looks for the runway screens and the camera feed: light strips, editorial grades, safe photo flashes, glossy floor mirror, chrome, pop silhouettes, paparazzi sparks and couture blur."}
@common
// ---- Runway helpers (prefix rw) ----
vec3 rwHSV(vec3 c){vec4 K=vec4(0.,-1./3.,2./3.,-1.);vec4 p=mix(vec4(c.bg,K.wz),vec4(c.gb,K.xy),step(c.b,c.g));
  vec4 q=mix(vec4(p.xyw,c.r),vec4(c.r,p.yzx),step(p.x,c.r));float d=q.x-min(q.w,q.y);
  return vec3(abs(q.z+(q.w-q.y)/(6.*d+1e-10)),d/(q.x+1e-10),q.x);}
vec3 rwSat(vec3 c,float s){return max(mix(vec3(luma(c)),c,s),0.);}
float rwGrain(vec2 uv,float sz){float f=floor(uTime*24.);vec2 g=floor(uv*uRes/sz);
  return (h21(g+f*vec2(31.,77.))-.5)*.8+(h21(uv*uRes+f*vec2(7.,3.))-.5)*.4;}
vec3 rwBloom(vec2 uv){return textureLod(uSrc,uv,2.5).rgb*.4+textureLod(uSrc,uv,4.).rgb*.35+textureLod(uSrc,uv,5.5).rgb*.25;}
vec3 rwKnee(vec3 c){vec3 o=max(c-.85,0.);return min(c,vec3(.85))+o/(1.+o*4.);}
@style {"id":"rw-strip","label":"Catwalk Light Strip","desc":"A thin line of light runs along the runway edge at the models' pace, with a comet tail and a soft spill of light onto the picture.","events":[8,15,6],"weight":"light","params":[["Height",0.06],["Pace",0.35],["Tail length",0.4],["Colour",0.1],["Tint",0.0],["Glow",0.55],["Strips",0,{"steps":["Bottom","Bottom and top","Centre"]}],["Lock to beat",1,"toggle"]]}
float rwStrip(vec2 p,float y0,float ph,float L,float A,float dir,out float spill){
  float dy=p.y-y0;float px=1./uRes.y;
  float hx=mix(-A*.5-.05,A*.5+L*2.,ph);float along=(p.x*dir-hx);
  float comet=along<0.?exp(along/max(L,.01)):exp(-along/.004);
  float core=exp(-dy*dy/(px*px*2.2));
  float halo=exp(-abs(dy)/.006)*.45+exp(-abs(dy)/.04)*.1;
  float base=.18;
  spill=exp(-abs(dy)/.18)*comet;
  return (core+halo)*(base+comet*1.6)+exp(-length(vec2(along*.6,dy))/.012)*.9*step(-.3,along);
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 s=src(uv).rgb;
  float ph=uP7>.5?fract(uBeats/8.):fract(tmod(mix(.05,.5,uP1),1.));
  float L=mix(.05,1.2,uP2);int mode=opt(uP6,3);
  vec3 lc=mix(vec3(1.,.97,.92),hsv(uP3,.75,1.),uP4);
  float sp=0.,sp2=0.;float y0=-.5+mix(.012,.35,uP0);
  float l=0.;
  if(mode==2){l=rwStrip(p,0.,ph,L,A.x,1.,sp);}
  else{l=rwStrip(p,y0,ph,L,A.x,1.,sp);if(mode==1){l+=rwStrip(p,-y0,ph,L,A.x,-1.,sp2);sp+=sp2;}}
  vec3 c=s*(1.+sp*uP5*.9)+lc*sp*uP5*.06;
  c+=lc*l*mix(.6,1.3,uP5);
  return rwKnee(c);
}
@style {"id":"rw-mono","label":"Monochrome Chic","desc":"High-contrast editorial black and white that keeps one chosen colour alive, so a red dress or a brand colour leaps out.","events":[8,15,6,7],"weight":"light","params":[["Keep colour",0.97],["Colour width",0.35],["Contrast",0.6],["Grain",0.25],["Accent boost",0.5]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec3 h=rwHSV(s);
  float hd=abs(fract(h.x-uP0+.5)-.5);
  float w=mix(.02,.16,uP1);
  float keep=smoothstep(w+.04,w,hd)*smoothstep(.12,.35,h.y)*smoothstep(.03,.1,h.z);
  float l=luma(s);float lb=luma(textureLod(uSrc,uv,4.).rgb);
  l+=(l-lb)*uP2*.5;
  float lc=smoothstep(-.02,1.,l);l=mix(l,lc*lc*(3.-2.*lc),uP2);
  vec3 mono=vec3(max(l,0.))*vec3(1.,.995,.985);
  vec3 acc=rwSat(s,1.+uP4*.6)*(1.+uP4*.25);
  vec3 c=mix(mono,acc,keep);
  c+=rwGrain(uv,1.4)*uP3*.12*(1.-abs(l-.45));
  return max(c,0.);
}
@style {"id":"rw-flash","label":"Fashion Flash","desc":"A soft camera-flash pop on the beat (or at random like a photographer), then a quick recovery; never more than 3 flashes a second with Safe flash on.","events":[8,15,6,7,17],"weight":"light","params":[["Every",3,{"ints":[1,16]}],["Pattern",0,{"steps":["On the beat","Random photographer"]}],["Strength",0.55],["Decay",0.5],["Cool flash",0.4],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;float safe=uP5;
  float per=irange(uP0,1.,16.);float dec=mix(3.,14.,uP3);
  float env;
  if(opt(uP1,2)==0)env=flashEnv(per,dec,safe);
  else{float P=safePer(1.,safe);float id=floor(uBeats/P);env=flashEnv(1.,dec,safe)*step(.55,h11(id*1.37+.2))*mix(.6,1.,h11(id*3.1));}
  env*=uP2;
  vec3 fc=mix(vec3(1.,.97,.92),vec3(.92,.97,1.04),uP4);
  vec3 bl=rwBloom(uv);
  vec3 c=s*(1.+env*1.1)+bl*fc*env*.8+fc*env*.12;
  vec2 q=(uv-.5)*aspect();
  c*=1.-env*.12*smoothstep(.3,1.,length(q));
  return rwKnee(c);
}
@style {"id":"rw-editorial","label":"Editorial Grain","desc":"Magazine-page grade: matte blacks, muted colour, warm highlights over cool shadows, crisp detail and visible film grain.","events":[8,15,16,6],"weight":"light","params":[["Grain",0.5],["Matte fade",0.45],["Split tone",0.5],["Muted colour",0.45],["Crispness",0.4]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec3 b=textureLod(uSrc,uv,1.4).rgb;
  vec3 c=max(s+(s-b)*uP4*1.2,0.);
  float l=luma(c);
  float lc=smoothstep(.02,.98,l);
  c*=mix(1.,(lc*lc*(3.-2.*lc))/max(l,.02),.35);
  c=rwSat(c,mix(1.,.55,uP3));
  l=luma(c);
  c+=mix(vec3(-.02,.0,.035),vec3(.035,.012,-.02),smoothstep(.15,.7,l))*uP2*1.6;
  c=c*(1.-uP1*.14)+vec3(.075,.07,.072)*uP1;
  c+=rwGrain(uv,mix(1.,2.2,uP0))*uP0*.14*(1.-abs(l-.45)*.9);
  return max(c,0.);
}
@style {"id":"rw-mirror","label":"Mirror Runway","desc":"Turns the lower part of the screen into a glossy black runway floor that reflects the picture, softening and rippling with distance.","events":[8,15,6,7],"weight":"light","params":[["Floor line",0.3],["Gloss",0.6],["Soften with distance",0.5],["Ripple",0.2],["Dark glass",0.45],["Floor sheen",0.4]]}
vec3 fx(vec2 uv){
  float ym=mix(.12,.5,uP0);
  vec3 s=src(uv).rgb;
  if(uv.y>=ym){return s;}
  float d=(ym-uv.y)/ym;
  vec2 A=aspect();
  float rp=(vnoise(vec2(uv.x*A.x*14.,uv.y*60.-uTime*.6))-.5)*uP3*.02*(.3+d);
  vec2 r=vec2(uv.x+rp*.3,clamp(2.*ym-uv.y+rp,0.,1.));
  float lod=d*mix(0.,5.,uP2);
  vec3 rc=textureLod(uSrc,r,lod).rgb;
  float fres=mix(.85,.25,smoothstep(0.,1.,d));
  vec3 glass=mix(vec3(1.),vec3(.78,.84,.95),uP4);
  vec3 c=rc*glass*fres*mix(.25,1.,uP1)*(1.-uP4*.35);
  float px=1./uRes.y;
  float edge=exp(-(ym-uv.y)/(2.*px))*.25+exp(-(ym-uv.y)/.02)*.06;
  c+=luma(textureLod(uSrc,vec2(uv.x,ym+.01),3.).rgb)*edge*2.;
  float sh=exp(-pow((uv.x-.5)*A.x/(.25+d*.5),2.))*smoothstep(0.,.6,d)*.05*uP5;
  float strk=vnoise(vec2(uv.x*A.x*3.,uv.y*.5))*smoothstep(1.,.2,d);
  c+=vec3(.9,.93,1.)*(sh+strk*.03*uP5);
  return c;
}
@style {"id":"rw-chrome","label":"Chrome Fade","desc":"The picture turns to polished chrome (silver, gold, rose gold or pearl) with a light sheen that sweeps across; fade it in with Chrome amount.","events":[8,15,6,7],"weight":"medium","params":[["Chrome amount",0.8],["Metal",0,{"steps":["Silver","Gold","Rose gold","Pearl"]}],["Relief",0.5],["Sheen speed",0.35],["Contrast",0.5]]}
float rwL(vec2 uv){return luma(textureLod(uSrc,uv,1.6).rgb);}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 A=aspect();vec2 px=2./uRes;
  float l=rwL(uv);
  vec2 g=vec2(rwL(uv+vec2(px.x,0.))-rwL(uv-vec2(px.x,0.)),rwL(uv+vec2(0.,px.y))-rwL(uv-vec2(0.,px.y)));
  vec3 n=normalize(vec3(-g*mix(4.,26.,uP2),1.));
  float t=n.y*.5+l*2.4;
  float env=.5+.5*cos(t*TAU*1.1+.9);
  env=mix(env,smoothstep(.15,.85,env),uP4);
  float sky=smoothstep(-.2,.6,n.y);
  float v=mix(env*.75,env,sky)+.08;
  int m=opt(uP1,4);
  vec3 tA=m==0?vec3(.05,.055,.065):m==1?vec3(.12,.07,.02):m==2?vec3(.14,.06,.05):vec3(.08,.08,.1);
  vec3 tB=m==0?vec3(.96,.98,1.):m==1?vec3(1.,.88,.55):m==2?vec3(1.,.8,.72):vec3(.98,.95,1.);
  vec3 ch=mix(tA,tB,v);
  if(m==3)ch+=hsv(fract(t*.7+.1),.25,.12)*v;
  float sweep=tmod(mix(.05,.4,uP3),1.)*2.4-.7;
  float band=exp(-pow((uv.x*A.x*.6+uv.y*.6-sweep*A.x*.6)/.06,2.));
  ch+=tB*band*.55*(.3+v);
  ch+=pow(max(n.z*0.+env-.85,0.)*6.,2.)*.35;
  vec3 c=mix(s,ch*(.12+.95*smoothstep(.0,.3,l)),uP0);
  return max(c,0.);
}
@style {"id":"rw-silhouette","label":"Silhouette Pop","desc":"Pop-art silhouette: bright shapes become one flat colour against a bold dotted backdrop; the colour pairs change every 4 bars.","events":[8,15,6,17],"weight":"light","params":[["Threshold",0.3],["Softness",0.25],["Figure",0,{"steps":["Black","White","Colour"]}],["Backdrop colour",0.92],["Dots",0.35],["Change every 4 bars",1,"toggle"],["Invert",0,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float l=luma(textureLod(uSrc,uv,1.).rgb);
  float th=mix(.05,.7,uP0);float sf=mix(.01,.15,uP1);
  float m=smoothstep(th-sf,th+sf,l);if(uP6>.5)m=1.-m;
  float idx=uP5>.5?bindex(16.):0.;
  float tr=uP5>.5?smoothstep(0.,.08,fract(uBeats/16.)):1.;
  float h0=fract(uP3+(idx-1.)*.37),h1=fract(uP3+idx*.37);
  vec3 bA=mix(hsv(h0,.8,.95),hsv(h1,.8,.95),tr);
  vec3 bB=mix(hsv(h0+.08,.85,.7),hsv(h1+.08,.85,.7),tr);
  vec2 dp=rot(.5)*p*mix(30.,70.,.5);vec2 df=fract(dp)-.5;
  float dr=.22+.18*(uv.y);
  float dots=smoothstep(dr+.06,dr-.06,length(df));
  vec3 bg=mix(bA,bB,dots*uP4);
  int f=opt(uP2,3);
  vec3 fc=f==0?vec3(.015):f==1?vec3(.98):hsv(fract(h1*tr+h0*(1.-tr)+.5),.85,.9);
  vec3 c=mix(bg,fc,m);
  c+=fc*(1.-m)*0.;
  float e=m*(1.-m)*4.;
  c+=vec3(1.)*e*.12*(1.-float(f==0));
  return c;
}
@style {"id":"rw-paparazzi","label":"Paparazzi Sparks","desc":"Little camera flashes pop around the frame like photographers in the crowd, each a bright star with a soft glow; rate is capped with Safe flash on.","events":[8,7,15,6,17],"weight":"medium","params":[["Density",0.6],["Size",0.55],["Brightness",0.85],["Star streaks",0.6],["Where",1,{"steps":["Everywhere","Bottom crowd","Sides"]}],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 A=aspect();vec2 p=(uv-.5)*A;
  float rate=mix(.35,2.4,uP0)*(uP5>.5?1.:1.8);
  int wh=opt(uP4,3);
  vec3 add=vec3(0.);
  for(int j=0;j<2;j++){
    float fj=float(j);
    vec2 sc=vec2(mix(3.5,5.5,fj),mix(2.5,3.8,fj));vec2 off=fj*vec2(.37,.61);
    vec2 g=p*sc+off;vec2 cid=floor(g);
    for(int k=0;k<9;k++){
      vec2 id=cid+vec2(float(k%3)-1.,float(k/3)-1.);
      float hc=h21(id+fj*17.);
      float ts=uTime*rate*mix(.7,1.3,hc)+hc*7.;float slot=floor(ts);float tt=fract(ts)/rate;
      float on=step(.55,h21(id+slot*vec2(.37,1.91)+fj));
      vec2 cp=(id+.15+.7*h22(id+slot*1.3+fj*5.)-off)/sc;
      float w=1.;
      if(wh==1)w=smoothstep(.05,-.2,cp.y);
      else if(wh==2)w=smoothstep(A.x*.18,A.x*.32,abs(cp.x));
      float env=exp(-tt*mix(14.,8.,uP1))*on*w;
      vec2 d=p-cp;float r=length(d);
      float sz=mix(.003,.014,uP1)*mix(.8,1.2,hc);
      float core=exp(-r/sz)*2.+exp(-r/(sz*5.))*.45+exp(-r/(sz*14.))*.12;
      float st=exp(-abs(d.y)/(sz*.2))*exp(-abs(d.x)/(sz*mix(3.,16.,uP3)))+exp(-abs(d.x)/(sz*.2))*exp(-abs(d.y)/(sz*mix(2.,10.,uP3)));
      float lt=(core+st*uP3*1.2)*env;
      add+=vec3(.95,.97,1.)*lt;
      add+=s*env*exp(-r/.1)*.7;
    }
  }
  vec3 c=s+add*uP2;
  return rwKnee(c);
}
@style {"id":"rw-couture","label":"Couture Blur Edge","desc":"Keeps the centre sharp while the edges melt into a dreamy, softly coloured blur with a prism fringe, like a lens made for fashion film.","events":[8,4,15,7],"weight":"light","params":[["Sharp area",0.45],["Blur",0.6],["Prism fringe",0.45],["Edge colour",0.9],["Edge tint",0.3],["Shape",0,{"steps":["Oval","Horizontal band"]}]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float r=opt(uP5,2)==0?length(p*vec2(.82,1.)):abs(p.y)*1.3;
  float R=mix(.08,.55,uP0);
  float m=smoothstep(R,R+.35,r);
  float lod=m*mix(1.5,6.,uP1);
  vec2 dir=(uv-.5);float fr=m*uP2*.012;
  vec3 c=vec3(textureLod(uSrc,uv+dir*fr,lod).r,textureLod(uSrc,uv,lod).g,textureLod(uSrc,uv-dir*fr,lod).b);
  vec3 s=src(uv).rgb;
  c=mix(s,c,smoothstep(0.,.25,m));
  vec3 tc=hsv(uP3,.45,1.);
  c=mix(c,c*tc*1.15+tc*.04,m*uP4);
  c+=textureLod(uSrc,uv,5.).rgb*m*.25*uP1;
  return rwKnee(c);
}
@style {"id":"rw-gloss","label":"Gloss Highlights","desc":"Glossy, expensive highlights: bright points bloom into fine star streaks that twinkle, and a slow sheen glides across.","events":[8,7,15,6,4],"weight":"medium","params":[["Threshold",0.4],["Star length",0.5],["Star shape",1,{"steps":["Cross","X","Six point"]}],["Sparkle",0.5],["Sheen",0.4],["Strength",0.7]]}
float rwH(vec2 uv,float th){return max(luma(textureLod(uSrc,uv,.6).rgb)-th,0.)/(1.-th);}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 A=aspect();
  float th=mix(.3,.9,uP0);
  int shp=opt(uP2,3);
  float L=mix(.01,.06,uP1);
  float st=0.;
  for(int d=0;d<3;d++){
    if(d==2&&shp!=2)break;
    float an=shp==0?float(d)*PI*.5:shp==1?PI*.25+float(d)*PI*.5:float(d)*PI/3.+PI/6.;
    vec2 dv=vec2(cos(an),sin(an))/A;
    for(int i=1;i<=5;i++){
      float fi=float(i)/5.;vec2 o=dv*L*fi;float w=pow(1.-fi,1.6);
      st+=(rwH(uv+o,th)+rwH(uv-o,th))*w;
    }
  }
  st*=.45;
  float tw=.6+.8*vnoise(uv*aspect()*40.+uTime*3.)*uP3;
  vec3 hc=vec3(1.,.97,.93);
  vec3 c=s+hc*st*tw*uP5*1.6;
  float h0=rwH(uv,th);c+=hc*h0*h0*uP5*.6;
  float sw=tmod(.07,1.)*3.-1.;
  float band=exp(-pow((uv.x*A.x-uv.y*.5-sw*A.x)/.08,2.));
  c+=s*band*uP4*.9*smoothstep(.1,.6,luma(s));
  return rwKnee(c);
}

@family {"family":"DropFX","fid":"IEDR","name":"IM Drop FX","kind":"effect","group":"Reveals & Drops","desc":"IMMINENCE: beat-locked hits for the drop: shakes, punches, splits, shockwaves, safe strobes, stutters, tunnels, glitch, kaleido, rays and a build-up riser. Every flash keeps to 3 per second with Safe flash on."}
@common
// Every-N-beats choice used by most styles: steps 1, 2, 4, 8 beats
float drPer(float v){return exp2(float(opt(v,4)));}
// seconds since the last hit of an N-beat cycle, and the hit number
float drBloom(float tb,float hold){return smoothstep(0.,.3,tb)*(1.-smoothstep(hold,hold+.6,tb));}
float drSince(float per){return fract(uBeats/per)*per*secPerBeat();}
// mirror a coordinate back into the picture so nothing streaks at the edges
vec2 drM(vec2 uv){vec2 m=mod(uv,2.);return mix(m,2.-m,step(1.,m));}
@style {"id":"dr-shake","label":"Bass Shake","desc":"The whole picture jolts like a camera on a speaker stack on every hit, with a quick twist and motion blur, then settles.","events":[3,2,1,10,18],"weight":"light","params":[["Amount",0.5],["Every",0,{"steps":["1 beat","2 beats","4 beats","8 beats"]}],["Decay",0.5],["Twist",0.4],["Motion blur",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();
  float per=drPer(uP1);float t=drSince(per);float n=bindex(per);
  float env=exp(-t*mix(4.,14.,uP2));
  vec2 dir=normalize(h22(vec2(n,3.1))-.5+1e-3);
  float w=mix(28.,52.,h11(n+.3));
  float osc=sin(t*w)*env;
  vec2 jit=(vec2(vnoise(vec2(t*22.,n*7.)),vnoise(vec2(n*7.,t*22.)))-.5)*env;
  vec2 off=(dir*osc*.035+jit*.035)*uP0;
  float ang=osc*uP3*.06*(h11(n+1.7)>.5?1.:-1.)*uP0*2.;
  float zm=1.+env*uP0*.12;
  vec2 q=rot(ang)*((uv-.5)*A)/zm;
  vec2 u2=q/A+.5+off;
  vec2 vel=dir*cos(t*w)*env*uP0*.018*uP4;
  vec3 c=src(drM(u2)).rgb*.4+src(drM(u2+vel)).rgb*.3+src(drM(u2-vel)).rgb*.3;
  return c*(1.+env*uP0*.12);
}
@style {"id":"dr-zoom","label":"Zoom Punch","desc":"On each hit the picture punches in toward the viewer with a radial blur and darkened edges, then eases back.","events":[3,2,1,9,18],"weight":"medium","params":[["Amount",0.5],["Every",0,{"steps":["1 beat","2 beats","4 beats","8 beats"]}],["Blur",0.6],["Centre",0,{"steps":["Middle","Random point"]}],["Vignette",0.5],["Decay",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();
  float per=drPer(uP1);float t=drSince(per);float n=bindex(per);
  float env=exp(-t*mix(3.5,12.,uP5));
  float atk=smoothstep(0.,.03,t);
  float e=env*atk;
  vec2 c=opt(uP3,2)==1?(h22(vec2(n,9.))-.5)*.4:vec2(0.);
  vec2 p=(uv-.5)*A;
  float zm=1.+e*uP0*.35;
  vec2 q=(p-c)/zm+c;
  vec3 col=vec3(0.);float ws=0.;
  float bl=e*uP2*.12;
  for(int i=0;i<8;i++){
    float fi=float(i)/7.;
    vec2 s=c+(q-c)*(1.-bl*fi);
    float wgt=1.-fi*.6;
    col+=src(drM(s/A+.5)).rgb*wgt;ws+=wgt;
  }
  col/=ws;
  float r=length(p);
  col*=1.-e*uP4*smoothstep(.25,.95,r)*.85;
  return col*(1.+e*uP0*.18);
}
@style {"id":"dr-rgb","label":"RGB Split Hit","desc":"The colour channels tear apart on the hit, sideways, outward or at a random angle, with a few slipped slices, then snap back together.","events":[3,2,10,1],"weight":"light","params":[["Amount",0.5],["Every",0,{"steps":["1 beat","2 beats","4 beats","8 beats"]}],["Direction",0,{"steps":["Sideways","Outward","Random angle"]}],["Decay",0.5],["Slices",0.35]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float per=drPer(uP1);float t=drSince(per);float n=bindex(per);
  float env=exp(-t*mix(3.,12.,uP3));
  int m=opt(uP2,3);
  vec2 dir=m==0?vec2(1.,0.):m==1?p*1.6:normalize(h22(vec2(n,2.))-.5+1e-3);
  float row=floor(uv.y*mix(14.,40.,h11(n+.5)));
  float sl=step(.78,h11(row+n*13.))*(h11(row*1.7+n)-.5)*.09*uP4*env;
  vec2 u2=uv+vec2(sl,0.);
  vec2 o=dir/A*env*uP0*.035;
  vec3 c=vec3(src(drM(u2+o)).r,src(drM(u2)).g,src(drM(u2-o)).b);
  // a soft fringe so the split reads as light, not a cheap offset
  vec3 f=vec3(src(drM(u2+o*1.8)).r,0.,src(drM(u2-o*1.8)).b)*.25*env*uP0;
  return c+f;
}
@style {"id":"dr-shock","label":"Shockwave Ring","desc":"A ring of force bursts out from the middle on each hit, bending the picture like glass with a bright coloured rim.","events":[3,2,1,9,10,18],"weight":"light","params":[["Every",1,{"steps":["1 beat","2 beats","4 beats","8 beats"]}],["Strength",0.5],["Ring glow",0.5],["Speed",0.5],["Colour",0.58],["Tint",0.55]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float per=drPer(uP0);float t=drSince(per);
  float R=t*mix(.5,2.2,uP3);
  float maxR=length(A*.5)+.2;
  float fade=1.-smoothstep(maxR*.5,maxR,R);
  float w=.05+R*.06;
  float l=length(p);vec2 nr=p/max(l,1e-4);
  float d=(l-R)/w;
  float prof=-d*exp(-d*d);
  float d2=(l-R*.72)/(w*.7);
  float prof2=-d2*exp(-d2*d2)*.4;
  float k=(prof+prof2)*uP1*.06*fade*smoothstep(0.,.05,R);
  vec2 o=nr*k/A;
  vec3 c=vec3(src(drM(uv-o*1.15)).r,src(drM(uv-o)).g,src(drM(uv-o*.85)).b);
  vec3 rc=mix(vec3(1.),hsv(uP4,.7,1.),uP5);
  float dc=(l-R)/.004;
  float rim=exp(-dc*dc)*.9+exp(-d*d*2.)*.45+exp(-abs(d)*1.2)*.2;
  c=c*(1.+exp(-d*d)*.35*uP1*fade)+rc*rim*uP2*fade*smoothstep(0.,.05,R);
  c+=rc*exp(-l/.1)*exp(-t*10.)*uP2*.6;
  return c;
}
@style {"id":"dr-strobe","label":"Strobe Cut (safe)","desc":"Hard strobe hits locked to the beat: a white flash, a black cut or a burnt-out frame, never faster than 3 per second with Safe flash on.","events":[3,2,1,18],"weight":"light","params":[["Every",0,{"steps":["1 beat","2 beats","4 beats","8 beats"]}],["Mode",0,{"steps":["White flash","Blackout cut","Burn out"]}],["Level",0.7],["Length",0.35],["Colour",0,{"steps":["White","Warm white","Cool white"]}],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 c=src(uv).rgb;
  float per=drPer(uP0);bool safe=uP5>.5;
  float P=safePer(per,safe?1.:0.);
  float t=fract(uBeats/P)*P*secPerBeat();
  float len=mix(.025,.12,uP3);
  float env=clamp(smoothstep(len+.012,len,t)+exp(-max(t-len,0.)*40.)*.25*step(len,t),0.,1.);
  float lv=safe?min(uP2,.8):uP2;
  int ci=opt(uP4,3);
  vec3 fc=ci==0?vec3(1.):ci==1?vec3(1.,.86,.66):vec3(.8,.9,1.);
  int m=opt(uP1,3);
  if(m==0)return mix(c,fc,env*lv);
  if(m==1)return c*(1.-env*mix(.4,1.,lv));
  vec3 burn=min(c*(1.+3.*lv)+lv*.15,vec3(1.));
  return mix(c,burn*fc,env);
}
@style {"id":"dr-freeze","label":"Freeze Stutter","desc":"On random beats the picture catches and repeats a slice of itself in tight loops, like a DJ stutter, then lets go.","events":[3,2,10,1],"weight":"medium","params":[["Rate",1,{"steps":["1/2 beat","1/4 beat","1/8 beat","1/16 beat"]}],["Chance",0.6],["Mix",1.0],["Jitter",0.3],["Colour shift",0.3]]}
vec3 fx(vec2 uv){
  vec3 c=src(uv).rgb;
  float div=exp2(float(opt(uP0,4))+1.);
  float bt=floor(uBeats);float b=fract(uBeats);
  float on=step(h11(bt*1.37+.2),uP1)*step(.5,mod(bt,2.)+h11(bt)*.6);
  if(on<.5)return c;
  float k=floor(b*div);float ph=fract(b*div);
  float age=k/div*uFPB;
  vec2 j=(h22(vec2(k,bt))-.5)*.012*uP3*step(.5,k);
  vec3 h=hist(uv+j,age);
  float s=.004*uP4*step(.5,k);
  h=vec3(hist(uv+j+vec2(s,0.),age).r,h.g,hist(uv+j-vec2(s,0.),age).b);
  return mix(c,h,uP2);
}
@style {"id":"dr-tunnel","label":"Tunnel Slam","desc":"The clip wraps into an endless tunnel that rushes toward you and slams forward on every hit, with the original picture glowing at its heart.","events":[3,2,19,1],"weight":"medium","params":[["Mix",0.8],["Speed",0.35],["Slam",0.6],["Shape",0,{"steps":["Round","Square"]}],["Depth fog",0.5],["Every",0,{"steps":["1 beat","2 beats","4 beats","8 beats"]}]]}
vec3 fx(vec2 uv){
  vec3 c0=src(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float per=drPer(uP5);float tb=fract(uBeats/per);float n=bindex(per);
  float slam=(n+1.-exp(-tb*per*secPerBeat()*7.))*uP2*.5;
  float trav=tmod(mix(.05,.8,uP1),64.)+mod(slam,64.);
  float r=opt(uP3,2)==0?length(p):max(abs(p.x),abs(p.y))*1.15;
  r=max(r,1e-3);
  float a=atan(p.y,p.x)/TAU+.5;
  float z=.32/r+trav;
  vec2 tuv=vec2(abs(fract(a*2.)*2.-1.),abs(fract(z*.5)*2.-1.));
  float dv=.32/(r*r)/uRes.y,da=4./(TAU*r*uRes.y);
  float lod=log2(max(max(dv*uSrcRes.y,da*uSrcRes.x),1.));
  vec3 tc=textureLod(uSrc,tuv,lod).rgb;
  float fog=mix(1.,smoothstep(.02,.4,r),uP4);
  float hit=exp(-tb*per*secPerBeat()*6.);
  tc*=fog*(1.+hit*.35*uP2);
  // rings of light that rush past on the hit
  tc+=vec3(1.,.95,.9)*exp(-abs(fract(z*.5-.25)-.5)*30.)*hit*uP2*.25*smoothstep(.05,.3,r);
  float core=smoothstep(.17,.11,r);
  vec3 heart=src(clamp(p/.34/A+.5,0.,1.)).rgb*1.1;
  tc=mix(tc,heart,core*(1.-uP4*.3));
  return mix(c0,tc,uP0);
}
@style {"id":"dr-glitch","label":"Glitch Burst","desc":"Short digital bursts on the hit: blocks jump, rows tear, colours split and posterise, then the clip comes back clean.","events":[3,10,2,1],"weight":"light","params":[["Every",1,{"steps":["1 beat","2 beats","4 beats","8 beats"]}],["Amount",0.6],["Block size",0.5],["Colour glitch",0.5],["Length",0.4],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  float per=drPer(uP0);bool safe=uP5>.5;
  float P=safePer(per,safe?1.:0.);
  float t=fract(uBeats/P)*P*secPerBeat();
  float len=mix(.08,.45,uP4);
  float env=smoothstep(len,len*.4,t);
  vec3 c=src(uv).rgb;
  if(env<=0.)return c;
  float sd=floor(t*14.)+bindex(P)*17.;
  vec2 bs=vec2(mix(.03,.2,uP2)*mix(1.,3.,h11(sd)),mix(.015,.08,uP2));
  vec2 g=floor((uv+h22(vec2(sd,1.)))/bs);
  float hb=h21(g+sd*3.1);
  float on=step(hb,env*uP1*.55);
  vec2 off=(h22(g+sd*1.3)-.5)*vec2(.18,.03)*on;
  float row=floor(uv.y*mix(30.,90.,h11(sd+.4)));
  float tr=step(.82,h11(row+sd*5.))*env;
  off.x+=(h11(row*1.7+sd)-.5)*.07*tr*uP1;
  vec2 u2=uv+off;
  float cs=.01*env*uP3*(.4+on);
  vec3 g3=vec3(src(drM(u2+vec2(cs,0.))).r,src(drM(u2)).g,src(drM(u2-vec2(cs,0.))).b);
  vec3 post=floor(g3*4.+.5)/4.;
  g3=mix(g3,post,on*uP3);
  g3=mix(g3,g3.brg,on*step(.6,h21(g+sd))*uP3);
  // thin scan bars on the torn rows
  g3+=vec3(.6,.9,1.)*tr*.12*uP3*step(.5,fract(uv.y*uRes.y*.5));
  return g3;
}
@style {"id":"dr-kaleido","label":"Kaleido Drop","desc":"On the drop the clip blooms out of the centre into a spinning kaleidoscope, holds, then folds back into the plain picture.","events":[3,2,19,1],"weight":"light","params":[["Segments",5,{"ints":[3,12]}],["Every",0,{"steps":["Every bar","Every 2 bars","Every 4 bars","Always on"]}],["Hold",0.5],["Spin",0.5],["Zoom",0.4]]}
vec3 fx(vec2 uv){
  vec3 c0=src(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int em=opt(uP1,4);
  float per=4.*exp2(float(min(em,2)));
  float tb=fract(uBeats/per)*per;
  float holdB=mix(.5,3.5,uP2);
  float k=em==3?1.:drBloom(tb,holdB);
  float n=irange(uP0,3.,12.);
  float seg=TAU/n;
  float l=length(p);
  float a=atan(p.y,p.x)+uBeats*mix(-.25,.25,uP3)*.5;
  a=mod(a,seg);a=abs(a-seg*.5);
  float zm=mix(1.,.45,uP4);
  vec2 q=vec2(cos(a),sin(a))*l*zm;
  q=rot(.3)*q;
  vec3 kc=src(drM(q/A+.5+.02)).rgb;
  float diag=length(A*.5)+.1;
  float R=k*diag*1.05;
  float m=smoothstep(R+.004,R-.004,l)*step(.001,k);
  vec3 col=mix(c0,kc,m);
  col+=vec3(1.,.95,.9)*exp(-abs(l-R)/.012)*step(.001,k)*step(k,.999)*.5;
  return col;
}
@style {"id":"dr-invert","label":"Invert Pulse (safe)","desc":"The picture flips to its negative on the hit, full screen, in an expanding ring or a centre circle, softened and capped for safety.","events":[3,2,10,1],"weight":"light","params":[["Every",1,{"steps":["1 beat","2 beats","4 beats","8 beats"]}],["Strength",0.75],["Shape",0,{"steps":["Full screen","Expanding ring","Centre circle"]}],["Decay",0.5],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 c=src(uv).rgb;vec2 A=aspect();vec2 p=(uv-.5)*A;
  float per=drPer(uP0);bool safe=uP4>.5;
  float env=flashEnv(per,mix(3.,12.,uP3),safe?1.:0.);
  float P=safePer(per,safe?1.:0.);float t=fract(uBeats/P)*P*secPerBeat();
  float st=safe?min(uP1,.85):uP1;
  vec3 inv=1.-c;
  if(safe){float red=clamp((inv.r-max(inv.g,inv.b))*1.6,0.,1.);inv=mix(inv,vec3(luma(inv))*vec3(1.,.95,1.05),red*.8);}
  int sm=opt(uP2,3);
  float l=length(p);float mask=1.;
  if(sm==1){float R=t*1.6;float w=.08+R*.15;mask=exp(-pow(abs((l-R)/w),2.));env=max(env,exp(-t*1.5));}
  if(sm==2){float R=mix(.12,.42,env);mask=smoothstep(R+.004,R-.004,l);}
  return mix(c,inv,clamp(env*st*mask,0.,1.));
}
@style {"id":"dr-rays","label":"Light Burst Rays","desc":"The bright parts of the clip burst into god-rays that shoot out from the centre, top or bottom on each hit.","events":[1,2,3,7,18],"weight":"medium","params":[["Every",1,{"steps":["1 beat","2 beats","4 beats","8 beats"]}],["Strength",0.6],["Ray length",0.6],["From",0,{"steps":["Centre","Top","Bottom"]}],["Colour",0.1],["Tint",0.3],["Between hits",0.2]]}
vec3 fx(vec2 uv){
  vec3 c=src(uv).rgb;vec2 A=aspect();
  float per=drPer(uP0);float t=drSince(per);
  float env=max(exp(-t*5.),uP6*.6);
  int fm=opt(uP3,3);
  vec2 cp=fm==0?vec2(.5):fm==1?vec2(.5,1.05):vec2(.5,-.05);
  vec2 dv=(cp-uv)*mix(.3,.95,uP2)*env;
  vec3 acc=vec3(0.);float wsum=0.;
  float jit=h21(uv*uRes)*.9;
  for(int i=0;i<12;i++){
    float f=(float(i)+jit)/12.;
    vec3 s=textureLod(uSrc,uv+dv*f,2.).rgb;
    float w=1.-f*.7;
    acc+=max(s-.33,0.)*w;wsum+=w;
  }
  acc/=wsum;
  vec2 pp=(uv-cp)*A;
  float ang=atan(pp.y,pp.x);
  float spokes=pow(vnoise(vec2(ang*9.,floor(uBeats/per)*3.)),3.)*exp(-length(pp)*2.);
  vec3 tint=mix(vec3(1.),hsv(uP4,.55,1.),uP5);
  return c+(acc*4.5+spokes*.3*env)*tint*uP1*env*1.4;
}
@style {"id":"dr-riser","label":"Build-up Riser","desc":"Tension that grows over the phrase: slow push-in, shake, draining colour, closing edges and a snare-roll pulse that peaks white right on the drop.","events":[3,2,1,18],"weight":"medium","params":[["Length",1,{"steps":["8 beats","16 beats","32 beats","64 beats"]}],["Intensity",0.6],["Shake",0.4],["Colour drain",0.5],["Mode",0,{"steps":["Follow beats","Manual"]}],["Build",0.0],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float N=8.*exp2(float(opt(uP0,4)));
  bool man=opt(uP4,2)==1;bool safe=uP6>.5;
  float b=man?clamp(uP5,0.,1.):bphase(N);
  float c=pow(b,2.2)*uP1;
  float zm=1.+c*.18;
  vec2 sh=(vec2(vnoise(vec2(uTime*31.,1.)),vnoise(vec2(2.,uTime*29.)))-.5)*.016*c*c*uP2*4.;
  vec2 q=p/zm+sh;
  vec3 col=vec3(0.);float ws=0.;
  for(int i=0;i<6;i++){
    float f=float(i)/5.;
    vec2 s=q*(1.-c*.05*f);
    float co=c*.006*(1.+f);
    vec2 u=s/A+.5;
    col+=vec3(src(drM(u+vec2(co,0.))).r,src(drM(u)).g,src(drM(u-vec2(co,0.))).b)*(1.-f*.5);ws+=1.-f*.5;
  }
  col/=ws;
  col=mix(col,vec3(luma(col)),c*uP3*1.2);
  col*=1.-c*.75*smoothstep(.2,.9,length(p));
  // snare roll: the pulse doubles as the build climbs (smaller and capped at 3 per second with Safe flash)
  float rate=b<.5?1.:b<.75?2.:4.;
  if(safe)rate=min(rate,max(1.,floor(3.*secPerBeat())));
  float pulse=exp(-fract(uBeats*rate)*6.)*c*(safe?.12:.2);
  col*=1.+pulse;
  float wu=smoothstep(.8,1.,b)*c;
  col=col*(1.+wu*2.2)+vec3(1.,.97,.92)*wu*wu*.3;
  if(!man){float dt=fract(uBeats/N)*N*secPerBeat();col=mix(col,vec3(1.),exp(-dt*7.)*step(1.,uBeats)*uP1*(safe?.5:.8));}
  return col;
}

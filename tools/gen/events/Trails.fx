@family {"family":"Trails","fid":"IETR","name":"IM Trails","kind":"effect","group":"Feedback","desc":"IMMINENCE: feedback trails from the last frame: echoes, zoom and rotate feedback, wind smears, rainbow echoes, rising ghosts, fluid smears and an endless picture-in-picture tunnel. Speeds follow real time, so they look the same at any frame rate."}
@common
// ---- Trails helpers (prefix tr) ----
// how much of the last frame survives this frame, for a trail that fades by about 1/e in tau seconds
float trKeep(float tau){return exp(-clamp(uDT,.001,.1)/max(tau,.01));}
// per-frame amount scaled to real time (60 fps reference)
float trStep(float x){return x*clamp(uDT,.001,.1)*60.;}
vec2 trStep(vec2 x){return x*clamp(uDT,.001,.1)*60.;}
vec3 trSat(vec3 c,float s){return max(mix(vec3(luma(c)),c,s),0.);}
// gentle soft-clip so stacked trails glow instead of burning out
vec3 trTone(vec3 c){vec3 o=max(c-.8,0.);return min(c,vec3(.8))+o/(1.+o*3.);}
@style {"id":"tr-echo","label":"Echo Trails","desc":"Classic video echo: moving bright shapes leave a fading trail behind them; choose lighten, blend or soft add, and tint the trail.","events":[3,16,19,2,1],"weight":"light","params":[["Length",0.55],["Mode",0,{"steps":["Lighten","Blend","Soft add"]}],["Trail colour",0.6],["Tint",0.0],["Clear on bar",0,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;
  float k=trKeep(mix(.06,2.5,uP0*uP0));
  vec3 pr=prevf(uv)*k;
  pr=mix(pr,luma(pr)*hsv(uP2,.75,1.)*1.6,uP3*.8);
  if(uP4>.5)pr*=smoothstep(0.,.08,bphase(4.));
  int m=opt(uP1,3);
  vec3 c=m==0?max(s,pr):m==1?mix(s,pr,clamp(k*.92,0.,.92)):trTone(s+pr*.55);
  return c;
}
@style {"id":"tr-zoom","label":"Zoom Feedback","desc":"The last frame is zoomed a little every frame, so light streams outward (or inward) from a centre point, with an optional colour drift.","events":[3,2,19,1],"weight":"light","params":[["Zoom",0.4],["Length",0.6],["Direction",0,{"steps":["Out","In"]}],["Colour drift",0.2],["Centre X",0.5],["Centre Y",0.5],["Beat push",0.4]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 c0=vec2(uP4,uP5);
  float z=trStep(mix(.002,.03,uP0)*(1.+kick()*uP6*2.));
  if(opt(uP2,2)==1)z=-z;
  vec2 q=c0+(uv-c0)*(1.-z);
  vec3 pr=prevf(q)*trKeep(mix(.1,2.,uP1*uP1));
  pr=hue(pr,trStep(uP3*.04));
  return trTone(max(s,pr*1.02));
}
@style {"id":"tr-rotate","label":"Rotate Feedback","desc":"Each frame the trail turns and shrinks slightly, so moving light spirals around the centre; the spin can flip direction every 4 bars.","events":[3,2,19],"weight":"light","params":[["Spin",0.4],["Zoom",0.3],["Length",0.65],["Colour drift",0.15],["Flip every 4 bars",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 A=aspect();
  float dir=uP4>.5?(mod(bindex(16.),2.)<.5?1.:-1.):1.;
  float a=trStep(mix(.002,.03,uP0))*dir;
  float z=trStep(mix(-.004,.02,uP1));
  vec2 p=(uv-.5)*A;
  vec2 q=rot(a)*p*(1.-z);
  vec3 pr=prevf(q/A+.5)*trKeep(mix(.1,2.,uP2*uP2));
  pr=hue(pr,trStep(uP3*.04));
  return trTone(max(s,pr));
}
@style {"id":"tr-smear","label":"Smear Drift","desc":"The picture smears in the wind: trails stream in one direction with a little turbulence, like paint pulled across the screen.","events":[16,19,3,8],"weight":"light","params":[["Direction",0.25],["Strength",0.45],["Turbulence",0.4],["Length",0.7],["Mix",1.0]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 A=aspect();vec2 p=(uv-.5)*A;
  float an=uP0*TAU;vec2 d=vec2(cos(an),sin(an))/A;
  float t=uTime*.3;
  vec2 tb=vec2(vnoise(p*4.+vec2(t,0.))-.5,vnoise(p*4.+vec2(0.,t)+7.3)-.5)/A;
  vec2 q=uv-trStep(d*mix(.0005,.008,uP1)+tb*uP2*.006);
  vec3 pr=prevf(q)*trKeep(mix(.15,3.,uP3*uP3));
  vec3 c=max(s,pr);
  return mix(s,trTone(c),uP4);
}
@style {"id":"tr-colour","label":"Colour Echo","desc":"Every echo shifts hue, so movement leaves a rainbow of trails behind it; only parts brighter than the threshold leave trails.","events":[3,2,19,17],"weight":"light","params":[["Length",0.6],["Hue step",0.4],["Saturation",0.6],["Threshold",0.15],["Offset",0.2]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;
  float th=uP3*.6;
  vec3 si=s*smoothstep(th,th+.1,luma(s));
  vec2 off=vec2(0.,trStep(uP4*.004));
  vec3 pr=prevf(uv-off)*trKeep(mix(.1,2.2,uP0*uP0));
  pr=hue(pr,trStep(mix(.005,.12,uP1)));
  pr=trSat(pr,mix(1.,1.15,uP2));
  float w=smoothstep(.01,.08,luma(pr)-luma(s));
  vec3 c=mix(max(s,si),pr,w);
  return trTone(c);
}
@style {"id":"tr-ghost","label":"Motion Ghost","desc":"Moving people leave soft, pale ghosts that rise and blur as they fade, while the live picture stays sharp on top.","events":[16,19,1,12],"weight":"light","params":[["Length",0.6],["Rise",0.3],["Blur",0.5],["Ghost colour",0.55],["Ghost amount",0.75]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;
  vec2 q=uv-vec2(0.,trStep(uP1*.003));
  vec2 b=mix(.5,2.5,uP2)/uRes;
  vec3 pr=(prevf(q+vec2(b.x,0.))+prevf(q-vec2(b.x,0.))+prevf(q+vec2(0.,b.y))+prevf(q-vec2(0.,b.y)))*.25;
  pr*=trKeep(mix(.1,2.,uP0*uP0));
  vec3 gc=hsv(uP3,.35,1.);
  vec3 gh=mix(pr,luma(pr)*gc*1.15,.75);
  vec3 c=s+max(gh-s,0.)*uP4;
  return trTone(c);
}
@style {"id":"tr-fluid","label":"Fluid Smear","desc":"The picture melts into curling liquid: the trail is carried by slow swirling currents, with the bright parts of the clip feeding in fresh colour.","events":[19,3,16,2],"weight":"medium","params":[["Swirl",0.5],["Scale",0.4],["Length",0.7],["Feed",0.5],["Colour shift",0.15],["Beat stir",0.3]]}
float trN(vec2 p){return fbm(p)+.5*vnoise(p*2.3);}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 A=aspect();vec2 p=(uv-.5)*A*mix(1.5,5.,uP1);
  float t=tmod(.08,256.);
  vec2 pp=p+vec2(t,-t*.7);
  float e=.08;
  float n0=trN(pp);
  vec2 g=vec2(trN(pp+vec2(e,0.))-n0,trN(pp+vec2(0.,e))-n0)/e;
  vec2 v=vec2(g.y,-g.x);
  v*=mix(.0005,.006,uP0)*(1.+kick()*uP5*2.);
  vec3 pr=prevf(uv-trStep(1.)*v/A)*trKeep(mix(.2,4.,uP2*uP2));
  pr=hue(pr,trStep(uP4*.02));
  float feed=smoothstep(.08,.5,luma(s))*uP3+.04;
  vec3 c=mix(pr,max(s,pr),clamp(feed*1.5,0.,1.));
  c=mix(c,s,.03);
  return trTone(c);
}
@style {"id":"tr-infinity","label":"Infinity Tunnel","desc":"The picture holds a smaller copy of itself, which holds another, forever: an endless picture-in-picture tunnel behind the live picture, which can spin, with glowing frame edges.","events":[19,3,2,6],"weight":"light","params":[["Size",0.6],["Spin",0.3],["Frame glow",0.25],["Colour drift",0.2],["Shape",0,{"steps":["Rectangle","Circle"]}],["Frame colour",0.55]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 A=aspect();vec2 p=(uv-.5)*A;
  float sc=mix(.6,.92,uP0);
  float ang=(uP1-.5)*.25;
  vec2 q=rot(-ang)*p/sc;
  float d=opt(uP4,2)==0?sdRB(p,A*.5*sc,.02):length(p)-.5*sc;
  float px=1.5/uRes.y;
  float inside=smoothstep(px,-px,d);
  vec3 pr=prevf(q/A+.5)*.97;
  pr=hue(pr,uP3*.15);
  vec3 c=max(s,pr*inside*mix(1.,.85,smoothstep(.0,.3,luma(s))));
  vec3 fc=hsv(uP5,.6,1.);
  c+=fc*(smoothstep(px*1.5,0.,abs(d))*.8+exp(-abs(d)/.015)*.25)*uP2*(1.+kick()*.5);
  return trTone(c);
}

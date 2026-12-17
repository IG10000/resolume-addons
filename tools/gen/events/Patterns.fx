@family {"family":"Patterns","fid":"IEPT","name":"IM Patterns","kind":"source","group":"Patterns & Craft","desc":"IMMINENCE: original slow-moving pattern backdrops inspired by textile and craft techniques (strip weaving, resist dye, beadwork, mosaic, relief), with colour controls."}
@common
float ptSq(float x){return x*x;}
// hue shift (0 = the preset's own colours) and a gentle shoulder that keeps print colours true
vec3 ptFinish(vec3 c,vec2 uv,vec2 p,float shift){
  c=max(c,0.);c=hue(c,shift*TAU);c=max(c,0.);
  c*=1.-.14*dot(p,p);
  c=c-max(c-.82,0.)*.55;
  return max(c+grainN(uv)*.012,0.);
}
// a soft light band that glides across the cloth
float ptSheen(vec2 p,float t){float x=fract((p.x*.55+p.y*.35)*.28-t)-.5;return exp(-x*x*36.);}
float ptBand(float d,float w,float px){return smoothstep(w+px,w-px,abs(d));}
float ptTri(float x){return abs(fract(x)-.5)*2.;}
@style {"id":"pt-woven","label":"Woven Strip","desc":"Kente-inspired strip weaving: narrow woven strips sewn side by side, alternating pinstripe and patterned blocks, with real thread texture.","events":[20,13,4,17],"weight":"light","params":[["Strip size",0.5],["Drift",0.2],["Colours",0,{"steps":["Gold green red","Blue gold white","Orange purple green","Pink gold teal"]}],["Hue shift",0],["Thread texture",0.6],["Sheen",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,4);
  vec3 c0,c1,c2,c3;
  if(cs==0){c0=vec3(.95,.66,.07);c1=vec3(.04,.40,.14);c2=vec3(.72,.07,.05);c3=vec3(.03,.02,.015);}
  else if(cs==1){c0=vec3(.08,.22,.66);c1=vec3(.95,.72,.18);c2=vec3(.9,.88,.82);c3=vec3(.02,.02,.04);}
  else if(cs==2){c0=vec3(.95,.45,.05);c1=vec3(.38,.09,.48);c2=vec3(.08,.52,.28);c3=vec3(.03,.02,.02);}
  else {c0=vec3(.9,.28,.5);c1=vec3(.95,.74,.24);c2=vec3(.04,.48,.52);c3=vec3(.04,.02,.03);}
  float S=mix(9.,3.,uP0);
  vec2 q=p*S;q.y+=uTime*mix(0.,.3,uP1);
  float si=floor(q.x);float fxs=fract(q.x);
  float bh=1.25;
  float yo=q.y/bh+mod(si,2.)*.5;
  float bi=floor(yo);float fy=fract(yo);
  float px=S*1.5/uRes.y;
  vec3 col;float warp=1.-mod(bi,2.);
  float thr;
  if(warp>.5){
    float x=fxs*16.;float k=floor(x);
    int ks=int(mod(k,8.));
    col=c3;
    if(ks==1||ks==6)col=c0;
    if(ks==3||ks==4)col=mod(si,2.)<.5?c1:c2;
    if(ks==0||ks==7)col=mix(c3,c0,.15);
    thr=.82+.18*sin(fract(x)*PI);
    thr*=.93+.07*sin(fy*bh*TAU*30.+k);
  }else{
    float kind=floor(h21(vec2(mod(si,3.),mod(bi,7.)))*4.);
    vec2 f=vec2(fxs,fy);
    if(kind==0.){
      float b=floor(fy*9.);col=mod(b,2.)<.5?c0:c2;if(mod(b,4.)==1.)col=c3;
    }else if(kind==1.){
      vec2 g=floor(f*vec2(4.,5.));col=mod(g.x+g.y,2.)<.5?c0:c3;
      if(fy<.12||fy>.88)col=c1;
    }else if(kind==2.){
      float z=abs(fy-.5-.18*(ptTri(fxs*3.)-.5)*2.);
      col=mix(c0,c1,step(z,.12));col=mix(col,c3,step(abs(z-.18),.035));
    }else{
      vec2 d=abs(f-.5);float dm=d.x+d.y*.7;
      col=c2;col=mix(col,c0,step(dm,.32));col=mix(col,c3,step(dm,.2));col=mix(col,c1,step(dm,.08));
    }
    thr=.84+.16*sin(fract(fy*bh*20.)*PI);
    thr*=.95+.05*sin(fxs*TAU*16.);
  }
  col*=mix(1.,thr,uP4);
  float seam=min(fxs,1.-fxs);
  col*=mix(.55,1.,smoothstep(0.,.035+px,seam));
  col*=.88+.12*sin(fxs*PI);
  col*=.9+.12*smoothstep(.0,.06,min(fy,1.-fy));
  col+=vec3(1.,.95,.85)*ptSheen(p,uTime*.02)*uP5*.25;
  return ptFinish(col*1.05,uv,p,uP3);
}
@style {"id":"pt-indigo","label":"Indigo Resist","desc":"Adire-inspired resist dyeing: a grid of hand-drawn circles, dots and lines left pale against mottled deep indigo.","events":[20,4,17,19],"weight":"light","params":[["Pattern size",0.5],["Drift",0.15],["Colours",0,{"steps":["Indigo","Black indigo","Rust","Teal"]}],["Hue shift",0],["Dye bleed",0.5],["Mottling",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,4);
  vec3 deep,mid,pale;
  if(cs==0){deep=vec3(.02,.04,.16);mid=vec3(.08,.16,.42);pale=vec3(.74,.82,.92);}
  else if(cs==1){deep=vec3(.01,.012,.03);mid=vec3(.05,.07,.16);pale=vec3(.62,.68,.78);}
  else if(cs==2){deep=vec3(.22,.06,.02);mid=vec3(.5,.18,.06);pale=vec3(.95,.82,.62);}
  else {deep=vec3(.0,.1,.12);mid=vec3(.03,.3,.32);pale=vec3(.78,.92,.9);}
  float G=mix(7.,2.5,uP0);
  vec2 q=p*G+vec2(uTime*mix(0.,.08,uP1),0.);
  vec2 id=floor(q);vec2 f=fract(q)-.5;
  float px=G*1.5/uRes.y;
  float bl=mix(.005,.05,uP4);
  float n=(vnoise(q*22.)-.5)*bl+(vnoise(q*5.)-.5)*bl*.8;
  vec3 dye=mix(deep,mid,clamp(.35+fbm(q*.8)*uP5*1.1-.2,0.,1.));
  dye*=.85+.15*vnoise(q*vec2(3.,40.));
  float m=0.;
  float edge=max(abs(f.x),abs(f.y));
  m=max(m,ptBand(edge-.47,.018,px+bl));
  float kind=mod(id.x+id.y*2.,4.);
  float hk=h21(id);if(hk>.75)kind=mod(kind+1.,4.);
  if(kind==0.){
    float r=length(f);m=max(m,ptBand(fract(r*7.+.5)-.5+n*7.,.16,px*7.)*step(r,.4));
    m=max(m,smoothstep(.05+px,.05-px,r+n));
  }else if(kind==1.){
    vec2 g=fract(f*4.+.5)-.5;m=max(m,smoothstep(.2+px*4.,.2-px*4.,length(g)+n*4.)*step(edge,.43));
  }else if(kind==2.){
    float d=fract((f.x+f.y)*5.)-.5;m=max(m,ptBand(d+n*5.,.12,px*5.)*step(edge,.42));
  }else{
    vec2 a=abs(f);
    float leaf=length(vec2(a.x-a.y,(a.x+a.y-.26)*.45))-.07;
    m=max(m,smoothstep(px,-px,leaf+n)*step(edge,.42));
    m=max(m,ptBand(max(a.x,a.y)-.4+n,.015,px));
  }
  vec3 col=mix(dye,pale*mix(.85,1.,vnoise(q*9.)),m*.92);
  col+=mix(dye,pale,.3)*ptSheen(p,uTime*.015)*.12;
  return ptFinish(col,uv,p,uP3);
}
@style {"id":"pt-mudcloth","label":"Mudcloth Marks","desc":"Bogolan-inspired mud cloth: bands of hand-painted dashes, dots, zigzags and crosses in cream on dark earth.","events":[20,13,17,19],"weight":"light","params":[["Mark size",0.5],["Drift",0.15],["Colours",0,{"steps":["Black and cream","Rust and cream","Olive and cream","Ochre and black"]}],["Hue shift",0],["Hand wobble",0.5],["Cloth texture",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,4);
  vec3 bg,mk;
  if(cs==0){bg=vec3(.05,.035,.025);mk=vec3(.9,.84,.7);}
  else if(cs==1){bg=vec3(.32,.11,.04);mk=vec3(.93,.85,.7);}
  else if(cs==2){bg=vec3(.13,.13,.06);mk=vec3(.9,.86,.72);}
  else {bg=vec3(.75,.52,.18);mk=vec3(.05,.04,.03);}
  float S=mix(6.,2.,uP0);
  vec2 q=p*S+vec2(uTime*mix(0.,.06,uP1),0.);
  float px=S*1.5/uRes.y;
  vec2 w=q+(vec2(vnoise(q*5.),vnoise(q*5.+7.))-.5)*.04*uP4;
  float bi=floor(w.y*2.);float fy=fract(w.y*2.)-.5;
  float kind=mod(bi,6.);
  float m=0.;
  if(kind==0.){m=max(ptBand(fy-.3,.05,px*2.),ptBand(fy+.3,.05,px*2.));m=max(m,ptBand(fy,.02,px*2.));}
  else if(kind==1.){vec2 c=vec2(fract(w.x*4.)-.5,fy);m=smoothstep(px*4.,-px*4.,sdBox(c*vec2(1.,2.),vec2(.28,.22))-.04);}
  else if(kind==2.){float z=fy-(ptTri(w.x*2.)-.5)*.7;m=ptBand(z*.8,.07,px*2.);m=max(m,ptBand(fy-.42,.03,px*2.)+ptBand(fy+.42,.03,px*2.));}
  else if(kind==3.){vec2 c=vec2(fract(w.x*6.)-.5,fy*3.);m=smoothstep(.2+px*6.,.2-px*6.,length(c));}
  else if(kind==4.){vec2 c=vec2((fract(w.x*3.)-.5),fy*1.5);float d=min(abs(c.x-c.y),abs(c.x+c.y));m=ptBand(d,.06,px*3.)*step(max(abs(c.x),abs(c.y)),.36);}
  else {vec2 c=vec2(fract(w.x*2.5)-.5,fy);float d=max(abs(c.x),abs(c.y));m=max(ptBand(d-.36,.04,px*2.5),ptBand(d-.2,.04,px*2.5));m=max(m,smoothstep(.06,.04,d));}
  m*=.82+.18*vnoise(w*30.);
  vec3 b=bg*(.8+.4*fbm(q*1.3)*uP5+.15*uP5*(vnoise(q*vec2(60.,8.))-.5));
  vec3 col=mix(b,mk*(.85+.15*vnoise(w*12.)),clamp(m,0.,1.));
  return ptFinish(col,uv,p,uP3);
}
@style {"id":"pt-beads","label":"Beaded Rows","desc":"Rows of glossy glass beads in offset brick rows, forming diamonds and zigzags that slowly glide.","events":[20,4,17,19],"weight":"light","params":[["Bead size",0.5],["Drift",0.2],["Colours",0,{"steps":["Fiesta","Coral and gold","Royal","Ocean","Earth"]}],["Hue shift",0],["Pattern",0,{"steps":["Diamonds","Zigzag","Stripes"]}],["Shine",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,5);
  float S=mix(60.,20.,uP0);
  vec2 q=p*S+vec2(uTime*mix(0.,1.2,uP1),0.);
  float row=floor(q.y);float x=q.x+mod(row,2.)*.5;float ci=floor(x);
  vec2 f=vec2(fract(x),fract(q.y))-.5;
  float k;int pk=opt(uP4,3);
  if(pk==0)k=floor((abs(mod(ci,16.)-8.)+abs(mod(row,16.)-8.))*.5);
  else if(pk==1)k=floor(mod(row+abs(mod(ci,12.)-6.),10.)*.5);
  else k=floor(mod(row,10.)*.5);
  int idx=int(mod(k,5.));
  vec3 c0,c1,c2,c3,c4;
  if(cs==0){c0=vec3(.85,.05,.06);c1=vec3(.95,.93,.88);c2=vec3(.05,.22,.7);c3=vec3(.98,.75,.05);c4=vec3(.05,.5,.2);}
  else if(cs==1){c0=vec3(.95,.38,.3);c1=vec3(.98,.78,.3);c2=vec3(.98,.92,.85);c3=vec3(.55,.12,.15);c4=vec3(.9,.55,.4);}
  else if(cs==2){c0=vec3(.3,.05,.45);c1=vec3(.95,.75,.2);c2=vec3(.95,.93,.9);c3=vec3(.1,.1,.4);c4=vec3(.6,.1,.3);}
  else if(cs==3){c0=vec3(.02,.3,.55);c1=vec3(.1,.7,.75);c2=vec3(.92,.96,.98);c3=vec3(.05,.12,.3);c4=vec3(.3,.8,.6);}
  else {c0=vec3(.55,.2,.06);c1=vec3(.85,.6,.25);c2=vec3(.92,.86,.72);c3=vec3(.12,.07,.04);c4=vec3(.45,.4,.15);}
  vec3 bc=idx==0?c0:idx==1?c1:idx==2?c2:idx==3?c3:c4;
  float r=.46;vec2 e=f*vec2(1.,1.08);float l=length(e);float px=S*1.5/uRes.y;
  float body=smoothstep(r+px,r-px,l);
  vec3 n=vec3(e/r,sqrt(max(1.-l*l/(r*r),0.)));
  vec3 L=normalize(vec3(cos(uTime*.15)*.6,.5,.7));
  float dif=max(dot(n,L),0.);
  float sp=pow(max(dot(reflect(-L,n),vec3(0.,0.,1.)),0.),30.);
  float hole=smoothstep(.06,.1,length(e));
  vec3 col=bc*(.3+.75*dif)*mix(.6,1.,hole)+vec3(1.)*sp*uP5*.8+bc*ptSq(1.-n.z)*.3;
  col*=body;col+=vec3(.015)*(1.-body);
  return ptFinish(col,uv,p,uP3);
}
@style {"id":"pt-mosaic","label":"Mosaic Tiles","desc":"Small glazed stone tiles laid in rings around a centre, with petals of colour that ripple slowly outward.","events":[19,4,13,17],"weight":"light","params":[["Tile size",0.5],["Ripple speed",0.2],["Colours",0,{"steps":["Sea and terracotta","Gold and lapis","Emerald","Sunset"]}],["Hue shift",0],["Petals",2,{"ints":[4,12]}],["Gloss",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,4);
  vec3 c0,c1,c2,c3;
  if(cs==0){c0=vec3(.04,.2,.45);c1=vec3(.15,.55,.75);c2=vec3(.9,.88,.8);c3=vec3(.75,.32,.14);}
  else if(cs==1){c0=vec3(.05,.08,.35);c1=vec3(.12,.25,.65);c2=vec3(.95,.75,.3);c3=vec3(.7,.45,.12);}
  else if(cs==2){c0=vec3(.01,.2,.12);c1=vec3(.05,.48,.3);c2=vec3(.88,.9,.82);c3=vec3(.85,.65,.25);}
  else {c0=vec3(.4,.05,.1);c1=vec3(.85,.3,.1);c2=vec3(.98,.7,.25);c3=vec3(.2,.05,.25);}
  float S=mix(36.,12.,uP0);
  float r=length(p);float a=atan(p.y,p.x);
  float rs=r*S;float ri=floor(rs);float fr=fract(rs);
  float n=max(6.,floor(TAU*(ri+.5)));
  float an=a/TAU*n+h11(ri*3.7)*7.;float ti=floor(an);float fa=fract(an);
  float arc=TAU*(ri+.5)/n;
  vec2 lc=vec2((fa-.5)*arc,fr-.5);
  vec2 jit=(h22(vec2(ri,ti))-.5)*.08;
  float d=sdRB(lc-jit,vec2(arc*.5-.07,.43),.08);
  float px=1.5/uRes.y*S;
  float tile=smoothstep(px,-px,d);
  float np=irange(uP4,4.,12.);
  float ph=ri*.12-uTime*mix(.0,.3,uP1);
  float pet=cos(a*np)*.5+.5;
  float v=fract(ph+pet*.35);
  vec3 tc=v<.25?c0:v<.5?c1:v<.75?c2:c3;
  tc*=.85+.3*h21(vec2(ri,ti)+5.);
  float g=h21(vec2(ti,ri)+11.);
  vec2 L=vec2(cos(uTime*.2),sin(uTime*.2));
  float gl=pow(max(.5+.5*dot(normalize((h22(vec2(ri,ti)+3.)-.5)+.001),L),0.),6.)*uP5;
  vec3 col=tc*(.75+.35*(1.-length(lc)))+vec3(1.)*gl*.35;
  col=mix(vec3(.11,.1,.09)*(.8+.4*vnoise(p*80.)),col,tile);
  return ptFinish(col,uv,p,uP3);
}
@style {"id":"pt-batik","label":"Batik Wax Crackle","desc":"Batik-style dyed cloth: blooming flower and leaf shapes held back by wax, with fine dark crackle lines where dye crept into the cracks.","events":[20,4,17,19],"weight":"medium","params":[["Motif size",0.5],["Drift",0.15],["Colours",0,{"steps":["Indigo and cream","Brown and ochre","Red and black","Green and gold"]}],["Hue shift",0],["Crackle",0.55],["Dye depth",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,4);
  vec3 bg,m1,m2;
  if(cs==0){bg=vec3(.03,.06,.2);m1=vec3(.88,.84,.72);m2=vec3(.35,.5,.7);}
  else if(cs==1){bg=vec3(.2,.09,.03);m1=vec3(.85,.62,.25);m2=vec3(.95,.9,.75);}
  else if(cs==2){bg=vec3(.04,.02,.02);m1=vec3(.75,.08,.06);m2=vec3(.95,.8,.5);}
  else {bg=vec3(.02,.15,.08);m1=vec3(.9,.72,.25);m2=vec3(.95,.92,.8);}
  float S=mix(5.,1.8,uP0);
  vec2 q=p*S+vec2(uTime*mix(0.,.05,uP1),uTime*mix(0.,.02,uP1));
  float px=S*1.5/uRes.y;
  vec2 id=floor(q);vec2 f=fract(q)-.5;
  float rr=length(f);float a=atan(f.y,f.x)+h21(id)*1.5;
  float pet=.32*(.55+.45*pow(abs(cos(a*3.)),.6));
  float flower=smoothstep(px,-px,rr-pet);
  float inner=smoothstep(px,-px,rr-.11);
  float ring=ptBand(rr-.17,.018,px);
  vec2 g=fract(q+.5)-.5;
  vec2 gr=rot(.785)*g;
  float leaf=length(vec2(gr.x*2.4,gr.y))-.2;
  float leafm=smoothstep(px,-px,leaf)*(1.-flower);
  float vein=ptBand(gr.y,.008,px)*leafm;
  float dots=smoothstep(.04+px,.04-px,length(fract(q*4.)-.5))*(1.-flower)*(1.-leafm)*step(.5,h21(floor(q*4.)));
  vec3 dye=bg*(.75+.5*fbm(q*1.5)*uP5);
  vec3 col=dye;
  col=mix(col,m1*(.85+.2*vnoise(q*6.)),flower);
  col=mix(col,m2,ring*flower);
  col=mix(col,dye*1.5+.05,inner);
  col=mix(col,m2*.9,leafm);
  col=mix(col,dye,vein*.8);
  col=mix(col,m1,dots);
  vec2 cq=q*5.;vec2 cb=floor(cq);float f1=9.,f2=9.;
  for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){vec2 o=cb+vec2(i,j);float d=length(cq-o-h22(o));if(d<f1){f2=f1;f1=d;}else if(d<f2)f2=d;}
  float crack=smoothstep(.06,0.,f2-f1)*smoothstep(.3,.6,vnoise(q*3.))*uP4;
  col=mix(col,bg*.5,crack*.8*luma(col)*1.5);
  return ptFinish(col,uv,p,uP3);
}
@style {"id":"pt-raffia","label":"Raffia Weave","desc":"A basket weave of flat natural fibre strips going over and under, with dyed accent strips and soft shadows.","events":[20,19,17],"weight":"light","params":[["Weave size",0.5],["Drift",0.15],["Colours",1,{"steps":["Natural","Natural and red","Natural and black","Natural and teal"]}],["Hue shift",0],["Strips per block",1,{"ints":[2,4]}],["Fibre detail",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,4);
  vec3 nat=vec3(.82,.66,.38),acc=cs==1?vec3(.7,.1,.06):cs==2?vec3(.06,.05,.04):cs==3?vec3(.04,.45,.45):nat*.8;
  float S=mix(9.,3.,uP0);
  vec2 q=p*S+vec2(uTime*mix(0.,.08,uP1),0.);
  vec2 c=floor(q);vec2 f=fract(q);
  float hor=mod(c.x+c.y,2.);
  float along=hor>.5?f.x:f.y,across=hor>.5?f.y:f.x;
  float ns=irange(uP4,2.,4.);
  float k=floor(across*ns);float u=fract(across*ns);
  float px=S*ns*1.5/uRes.y;
  float sh=.62+.38*sin(u*PI);
  float gap=smoothstep(0.,.08+px,u)*smoothstep(1.,.92-px,u);
  float fib=1.;
  vec2 fq=hor>.5?vec2(q.x*2.,(c.y+across)*ns*14.):vec2(q.y*2.,(c.x+across)*ns*14.);
  fib=.82+.18*vnoise(vec2(fq.x*3.,fq.y))*uP5+.08*(vnoise(vec2(fq.x*.6,fq.y*.25))-.5);
  float dyed=step(.5,mod(c.x-c.y+(hor>.5?0.:1.),4.)*.5-.4)*step(.5,mod(k,2.));
  vec3 sc=mix(nat*(.9+.2*h21(c+k)),acc,cs==0?0.:dyed);
  float ao=smoothstep(0.,.18,along)*smoothstep(1.,.82,along);
  vec3 col=sc*sh*fib*gap*mix(.55,1.,ao);
  col+=vec3(.03,.02,.01);
  col*=1.+.15*ptSheen(p,uTime*.02);
  return ptFinish(col*1.05,uv,p,uP3);
}
@style {"id":"pt-bronze","label":"Bronze Relief","desc":"A cast-metal relief of interlocking rings and studs, lit by a slowly circling light, with green patina in the hollows.","events":[20,13,7,19],"weight":"medium","params":[["Relief size",0.5],["Light speed",0.3],["Metal",0,{"steps":["Bronze","Brass","Copper","Silver"]}],["Hue shift",0],["Patina",0.5],["Depth",0.6]]}
float ptRelief(vec2 q){
  vec2 f=fract(q)-.5;vec2 g=fract(q+.5)-.5;
  float h=0.;
  float d1=abs(length(f)-.32);h=max(h,sqrt(max(1.-ptSq(d1/.07),0.)));
  float d2=abs(length(g)-.18);h=max(h,.8*sqrt(max(1.-ptSq(d2/.05),0.)));
  float b=length(f);h=max(h,1.1*sqrt(max(1.-ptSq(b/.09),0.)));
  float s=length(g);h=max(h,.9*sqrt(max(1.-ptSq(s/.045),0.)));
  vec2 a=abs(f);float lin=min(abs(a.x-a.y),1.);h=max(h,.5*sqrt(max(1.-ptSq(lin/.03),0.))*step(.36,length(f))*step(length(f),.47));
  return h;
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int mt=opt(uP2,4);
  vec3 base=mt==0?vec3(.55,.33,.14):mt==1?vec3(.72,.58,.25):mt==2?vec3(.7,.3,.16):vec3(.62,.64,.67);
  vec3 pat=mt==2?vec3(.2,.55,.48):vec3(.18,.42,.36);
  float S=mix(6.,2.,uP0);vec2 q=p*S;
  float e=.01;
  float h=ptRelief(q);float hx=(ptRelief(q+vec2(e,0.))-h)/e,hy=(ptRelief(q+vec2(0.,e))-h)/e;
  vec3 N=normalize(vec3(-hx*mix(.05,.25,uP5),-hy*mix(.05,.25,uP5),1.));
  N=normalize(N+vec3((vnoise(q*18.)-.5)*.08,(vnoise(q*18.+5.)-.5)*.08,0.));
  float la=uTime*mix(.05,.6,uP1);
  vec3 L=normalize(vec3(cos(la),sin(la),.9));
  float dif=max(dot(N,L),0.);
  float sp=pow(max(dot(reflect(-L,N),vec3(0.,0.,1.)),0.),24.);
  float cav=1.-h;
  float pm=smoothstep(.58,.8,fbm(q*1.1+3.)+cav*.12)*uP4*smoothstep(.6,1.,cav)*.85;
  vec3 alb=mix(base,pat,pm);
  vec3 col=alb*(.12+1.*dif)+(base*1.4+.2)*sp*(1.-pm);
  col*=.6+.4*h+.1;
  return ptFinish(col*1.1,uv,p,uP3);
}
@style {"id":"pt-waxprint","label":"Wax-Print Circles","desc":"Ankara-inspired bold print: big concentric circles and dotted grounds in strong colours, with slight print offset and wax speckle.","events":[20,4,17,13],"weight":"light","params":[["Circle size",0.5],["Ripple speed",0.2],["Colours",0,{"steps":["Orange blue yellow","Pink and green","Royal","Earth"]}],["Hue shift",0],["Print offset",0.5],["Wax speckle",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,4);
  vec3 c0,c1,c2,ink;
  if(cs==0){c0=vec3(.98,.45,.05);c1=vec3(.05,.3,.75);c2=vec3(.98,.82,.1);ink=vec3(.04,.03,.03);}
  else if(cs==1){c0=vec3(.92,.2,.5);c1=vec3(.1,.6,.3);c2=vec3(.98,.85,.6);ink=vec3(.06,.03,.08);}
  else if(cs==2){c0=vec3(.35,.08,.5);c1=vec3(.95,.72,.15);c2=vec3(.1,.45,.8);ink=vec3(.03,.02,.06);}
  else {c0=vec3(.65,.25,.08);c1=vec3(.9,.7,.35);c2=vec3(.25,.35,.15);ink=vec3(.06,.03,.02);}
  float S=mix(5.,1.8,uP0);
  vec2 q=p*S;
  float row=floor(q.y);vec2 qq=vec2(q.x+mod(row,2.)*.5,q.y);
  vec2 id=floor(qq);vec2 f=fract(qq)-.5;
  float px=S*1.5/uRes.y;
  vec2 off=vec2(.018,-.012)*uP4;
  float r=length(f),ro=length(f+off);
  float t=uTime*mix(0.,.15,uP1);
  float bands=5.;
  float circ=smoothstep(.45+px,.45-px,r);
  float k=floor(ro*bands*2.-t);
  float kk=mod(k+floor(h21(id)*3.),3.);
  vec3 cc=kk<1.?c0:kk<2.?c1:c2;
  float il=ptBand(fract(r*bands*2.-t)-.5,.09,px*bands*2.);
  float half_=step(.5,h21(id));
  vec3 ground=c2*.95;
  vec2 dg=fract(q*7.)-.5;
  float dot_=smoothstep(.16+px*7.,.16-px*7.,length(dg));
  ground=mix(ground,c0,dot_);
  float diag=ptBand(fract((q.x-q.y)*3.5)-.5,.06,px*3.5);
  ground=mix(ground,ink,diag*.85);
  vec3 col=ground;
  float cin=circ;
  col=mix(col,cc,cin);
  col=mix(col,ink,il*cin);
  col=mix(col,ink,ptBand(r-.46,.015,px)*cin);
  col=mix(col,ink,smoothstep(.06+px,.06-px,ro)*circ);
  float sp=smoothstep(.72,.78,vnoise(q*28.))*uP5;
  col=mix(col,mix(col,vec3(1.),.6),sp*.7);
  return ptFinish(col,uv,p,uP3);
}
@style {"id":"pt-engraved","label":"Engraved Lines","desc":"Fine engraved rosettes and wavy lines like a security engraving, cut into a metal plate or printed in ink, with a light glint passing.","events":[7,13,5,19],"weight":"light","params":[["Line density",0.5],["Motion",0.2],["Finish",0,{"steps":["Silver plate","Gold plate","Green ink on paper","Blue ink on paper"]}],["Hue shift",0],["Rosette size",0.55],["Glint",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int fi=opt(uP2,4);
  vec3 plate,ink;
  if(fi==0){plate=vec3(.62,.64,.68);ink=vec3(.12,.13,.15);}
  else if(fi==1){plate=vec3(.78,.6,.28);ink=vec3(.25,.15,.05);}
  else if(fi==2){plate=vec3(.9,.9,.84);ink=vec3(.05,.3,.2);}
  else {plate=vec3(.9,.9,.86);ink=vec3(.06,.12,.38);}
  bool metal=fi<2;
  float D=mix(30.,80.,uP0);float t=uTime*mix(0.,.15,uP1);
  float R=mix(.25,.48,uP4);
  float r=length(p);float a=atan(p.y,p.x);
  float amp=.022*sin(PI*clamp(r/R,0.,1.))+.004;
  float v1=(r-amp*sin(a*12.+t))*D*.55;
  float v2=(r-amp*sin(a*12.+t+PI))*D*.55;
  float l1=abs(fract(v1)-.5)/max(fwidth(v1),1e-4);
  float l2=abs(fract(v2)-.5)/max(fwidth(v2),1e-4);
  float ros=max(smoothstep(2.,.6,l1*1.4),smoothstep(2.,.6,l2*1.4));
  float inR=smoothstep(R+.01,R-.01,r);
  float v3=p.y*D+1.5*sin(p.x*12.+t*2.)+.8*sin(p.x*31.-t);
  float l3=abs(fract(v3)-.5)/max(fwidth(v3),1e-4);
  float wav=smoothstep(2.,.6,l3*1.3);
  float ringB=ptBand(r-R-.015,.006,1.5/uRes.y)+ptBand(r-R-.035,.003,1.5/uRes.y);
  float m=mix(wav*.8,ros,inR)+ringB;
  m=clamp(m,0.,1.);
  vec3 col;
  if(metal){
    float br=.85+.15*vnoise(vec2(p.x*400.,p.y*3.));
    float gl=exp(-ptSq(fract((p.x+p.y*.5)*.25-uTime*.03)-.5)*60.)*uP5;
    col=plate*br*(.8+.25*smoothstep(-.5,.5,p.y))+plate*gl*.6;
    col=mix(col,ink+plate*.12,m*.85);
  }else{
    col=plate*(.95+.05*vnoise(p*200.));
    col=mix(col,ink,m*.9);
  }
  return ptFinish(col,uv,p,uP3);
}
@style {"id":"pt-arabesque","label":"Arabesque Tiles","desc":"Original geometric tilework: interlaced octagon and diamond bands with petal centres, glazed and gilded, with a slow light sweep.","events":[19,4,7,17],"weight":"light","params":[["Tile size",0.5],["Light sweep",0.3],["Colours",0,{"steps":["Turquoise and gold","Cobalt and white","Emerald and gold","Terracotta and cream"]}],["Hue shift",0],["Band width",0.5],["Glaze",0.5]]}
float ptOct(vec2 q){vec2 a=abs(q);return max(max(a.x,a.y),(a.x+a.y)*.70710678);}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,4);
  vec3 fA,fB,fC,ln;
  if(cs==0){fA=vec3(.02,.45,.5);fB=vec3(.04,.18,.35);fC=vec3(.92,.88,.78);ln=vec3(.9,.68,.28);}
  else if(cs==1){fA=vec3(.05,.15,.55);fB=vec3(.9,.92,.95);fC=vec3(.1,.35,.75);ln=vec3(.95,.95,.97);}
  else if(cs==2){fA=vec3(.02,.35,.2);fB=vec3(.01,.15,.1);fC=vec3(.9,.85,.7);ln=vec3(.9,.7,.3);}
  else {fA=vec3(.7,.3,.15);fB=vec3(.92,.86,.72);fC=vec3(.25,.35,.3);ln=vec3(.95,.9,.8);}
  float S=mix(5.,1.8,uP0);vec2 q=p*S;
  vec2 f=fract(q)-.5;vec2 g=fract(q+.5)-.5;
  float px=S*1.5/uRes.y;float w=mix(.012,.04,uP4);
  float o1=ptOct(f);
  float o2=ptOct(rot(PI/8.)*f);
  float dia=abs(g.x)+abs(g.y);
  vec3 col=fC;
  col=mix(col,fA,smoothstep(px,-px,o1-.5));
  col=mix(col,fB,smoothstep(px,-px,o2-.34));
  col=mix(col,fC,smoothstep(px,-px,o1-.2));
  vec2 ff=abs(f);if(ff.y>ff.x)ff=ff.yx;
  float pa=atan(f.y,f.x);float pr=length(f);
  float pet=pr-.16*(.45+.55*abs(cos(pa*4.)));
  col=mix(col,fA*.8,smoothstep(px,-px,pet)*smoothstep(-px,px,pr-.05));
  col=mix(col,fB,smoothstep(px,-px,dia-.16));
  float bands=0.;
  bands=max(bands,ptBand(o1-.5,w,px));
  bands=max(bands,ptBand(o2-.34,w,px));
  bands=max(bands,ptBand(dia-.16,w*.8,px));
  bands=max(bands,ptBand(o1-.2,w*.6,px));
  float edge=max(max(ptBand(o1-.5,w+.012,px),ptBand(o2-.34,w+.012,px)),ptBand(dia-.16,w*.8+.012,px));
  col=mix(col,col*.35,edge*(1.-bands));
  float sw=exp(-ptSq(fract((p.x*.5+p.y*.8)*.3-uTime*mix(.0,.08,uP1))-.5)*50.);
  col=mix(col,ln*(1.+sw*.8),bands);
  col*=.9+.1*vnoise(q*9.);
  col+=vec3(1.)*sw*uP5*.15*(1.-bands);
  return ptFinish(col,uv,p,uP3);
}
@style {"id":"pt-mandala","label":"Mandala Bloom","desc":"An original layered mandala of petal rings that turn gently in opposite directions and slowly breathe open.","events":[19,4,17,20],"weight":"medium","params":[["Size",0.55],["Turn speed",0.2],["Colours",0,{"steps":["Sunset","Lotus","Ocean","Gold on black"]}],["Hue shift",0],["Bloom",0.5],["Line glow",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;int cs=opt(uP2,4);
  vec3 c0,c1,c2,c3;
  if(cs==0){c0=vec3(.25,.02,.12);c1=vec3(.85,.2,.15);c2=vec3(.98,.6,.1);c3=vec3(1.,.9,.6);}
  else if(cs==1){c0=vec3(.12,.02,.15);c1=vec3(.8,.3,.55);c2=vec3(.98,.7,.8);c3=vec3(1.,.95,.9);}
  else if(cs==2){c0=vec3(.0,.04,.12);c1=vec3(.05,.35,.6);c2=vec3(.2,.75,.8);c3=vec3(.85,1.,.95);}
  else {c0=vec3(.015,.01,.01);c1=vec3(.45,.28,.08);c2=vec3(.85,.62,.24);c3=vec3(1.,.93,.7);}
  float sz=mix(.6,1.6,uP0);
  float br=1.+.06*uP4*sin(uTime*.25);
  float r=length(p)/(.5*sz*br);float a=atan(p.y,p.x);
  float t=uTime*mix(0.,.12,uP1);
  float px=1.5/uRes.y/(.5*sz);
  vec3 col=c0*(.6+.4*exp(-r*1.5));
  float lines=0.;
  float bnd0[5]=float[5](.12,.3,.52,.74,.9);
  for(int i=0;i<4;i++){
    float fi=float(i);
    float r0=bnd0[i],r1=bnd0[i+1];
    if(r<r0-.02||r>r1+.02)continue;
    float n=fi==0.?8.:fi==1.?12.:fi==2.?16.:24.;
    float dir=mod(fi,2.)<.5?1.:-1.;
    float aa=a+dir*t*(1.+fi*.3);
    float sw=TAU/n;float am=mod(aa+sw*.5,sw)-sw*.5;
    float x=(r-r0)/(r1-r0);
    float wid=sw*.5*mix(.75,1.,uP4)*max(sin(PI*pow(clamp(x,0.,1.),.6)),0.);
    float d=(abs(am)-wid)*r;
    float pm=smoothstep(px,-px,d)*step(0.,x)*step(x,1.);
    vec3 pc=mix(i==0?c2:i==1?c1:i==2?c2:c1,c3,x*.5);
    pc*=.75+.35*(1.-abs(am)/(sw*.5));
    col=mix(col,pc,pm);
    lines=max(lines,ptBand(d,.004,px)*step(0.,x)*step(x,1.));
    float vein=ptBand(am*r,.0025,px)*step(.15,x)*step(x,.85)*pm;
    lines=max(lines,vein*.7);
    lines=max(lines,ptBand(r-r1,.005,px));
    float dots=smoothstep(.012+px,.012-px,length(vec2(am*r,r-r1-.02)))*step(abs(am),sw*.5);
    col=mix(col,c3,dots);
  }
  col=mix(col,c3,smoothstep(.07+px,.07-px,r));
  col=mix(col,c1,smoothstep(.04+px,.04-px,r));
  col=mix(col,c3*1.1,lines*(.6+.4*uP5));
  col+=c2*exp(-max(r-.9,0.)*4.)*.15*uP5*smoothstep(.85,.95,r);
  float rays=pow(.5+.5*cos(a*32.-t*.5),8.)*smoothstep(.95,1.4,r)*exp(-(r-1.)*1.5);
  col+=c2*rays*.12;
  return ptFinish(col*1.05,uv,p,uP3);
}

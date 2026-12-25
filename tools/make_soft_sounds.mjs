// The truck, the bell, a kid who falls, kids who giggle: assets/sounds/*.wav, node tools/make_soft_sounds.mjs
// Soft and simple. The kids have no voice: they are little wooden notes.
import fs from'fs';const R=48000,PI=Math.PI;let sd=7;const rnd=()=>{sd|=0;sd=sd+0x6D2B79F5|0;let t=Math.imul(sd^sd>>>15,1|sd);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296},rng=(a,b)=>a+(b-a)*rnd(),E=s=>new Float64Array(Math.round(s*R));
const bq=(x,k,f,q=.7)=>{const w=2*PI*f/R,c=Math.cos(w),a=Math.sin(w)/2/q,b=k=='low'?[(1-c)/2,1-c,(1-c)/2]:k=='high'?[(1+c)/2,-1-c,(1+c)/2]:[a,0,-a],A=1+a,y=new Float64Array(x.length);let x1=0,x2=0,y1=0,y2=0;for(let i=0;i<x.length;i++){const v=(b[0]*x[i]+b[1]*x1+b[2]*x2+2*c*y1-(1-a)*y2)/A;x2=x1;x1=x[i];y2=y1;y1=v;y[i]=v}return y};
const pk=x=>x.reduce((m,v)=>Math.max(m,Math.abs(v)),1e-9);
const wav=(x,f)=>{const b=Buffer.alloc(44+x.length*2);b.write('RIFF');b.writeUInt32LE(36+x.length*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(R,24);b.writeUInt32LE(R*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(x.length*2,40);x.forEach((v,i)=>b.writeInt16LE(Math.round(Math.max(-1,Math.min(1,v))*32767),44+i*2));fs.writeFileSync(f,b)};
const lin=(pts,t)=>{for(let i=1;i<pts.length;i++)if(t<=pts[i][0]){const[a,b]=[pts[i-1],pts[i]];return b[1]===a[1]?a[1]:a[1]+(b[1]-a[1])*(t-a[0])/(b[0]-a[0])}return pts.at(-1)[1]};
const rms=x=>{const w=Math.round(.06*R);let e=0,m=0;for(let i=0;i<x.length;i++){e+=x[i]**2;if(i>=w)e-=x[i-w]**2;m=Math.max(m,e/w)}return Math.sqrt(m)};
const M={
 food:{m:[[120,1],[190,.9],[330,.8],[560,.55]],loss:.17,max:.03}};
// Everything that touches gives a small push; the thing answers with its own notes.
const ring=(o,mat,x,g,up=1)=>{for(const[f,a]of M[mat].m){const h=f*up*rng(.99,1.01),d=Math.min(M[mat].max,1/(PI*h*M[mat].loss)),r=Math.exp(-1/(d*R)),c=2*r*Math.cos(2*PI*h/R),k=a*g*Math.min(1,h/420)**.8*Math.sin(2*PI*h/R);let y1=0,y2=0;for(let i=0;i<x.length&&i<o.length;i++){const y=c*y1-r*r*y2+x[i]*k;y2=y1;y1=y;o[i]+=y}}};
const touch=(x,at,ms,g=1)=>{const n=Math.max(4,Math.round(ms/1000*R)),s=Math.round(at*R);for(let i=0;i<n&&s+i<x.length;i++)x[s+i]+=g*2/n*Math.sin(PI*i/n)**2};
const tap=(o,at,mat,ms,g,up=1)=>{const x=E(o.length/R);touch(x,at,ms);ring(o,mat,x,g,up)};
const bell=(o,at,f,g,d,p=[[1,1,1],[2,.35,.6],[2.76,.2,.4]])=>{const s=Math.round(at*R);for(const[m,a,k]of p)for(let i=0;i<R*1.6&&s+i<o.length;i++)o[s+i]+=g*a*Math.sin(2*PI*f*m*i/R)*Math.min(1,i/R/.003)*Math.exp(-i/R/(d*k))};
// a truck: each firing of the engine shakes the exhaust and the cab. way: how near it is; rate: firings a second
const drive=(o,at,len,rate,way,g)=>{const n=Math.round(len*R),s=Math.round(at*R),x=new Float64Array(n);let p=0,k=0;for(let i=0;i<n;i++){const u=i/n;p+=lin(rate,u)/R;if(p>=1){p-=1;k++;const w=Math.round(R*.0014),q=[1,.72,.9,.66][k%4]*rng(.92,1.08);for(let j=0;j<w&&i+j<n;j++)x[i+j]+=q*2/w*Math.sin(PI*j/w)**2}}
 const y=new Float64Array(n);for(const[f,a,d]of[[84,.25,.022],[132,.45,.018],[215,.9,.014],[340,1,.012],[510,1,.009],[790,.8,.006],[1180,.5,.004]]){const r=Math.exp(-1/(d*R)),c=2*r*Math.cos(2*PI*f/R),K=a*Math.sin(2*PI*f/R);let y1=0,y2=0;for(let i=0;i<n;i++){const v=c*y1-r*r*y2+x[i]*K;y2=y1;y1=v;y[i]+=v}}
 let l1=0,l2=0;for(let i=0;i<n&&s+i<o.length;i++){const w=lin(way,i/n),c=1-Math.exp(-2*PI*(450+3200*w)/R);l1+=(y[i]-l1)*c;l2+=(l1-l2)*c;o[s+i]+=l2*g*w*Math.min(1,i/R/.05)*Math.min(1,(n-i)/R/.06)}};
const horn=(o,at,g)=>{for(const t of[0,.33]){const s=Math.round((at+t)*R);for(let i=0;i<R*.2&&s+i<o.length;i++){const u=i/R,e=Math.min(1,u/.02)*Math.min(1,(.2-u)/.04);for(const[f,a]of[[392,1],[494,.9],[784,.35],[988,.3],[1176,.15]])o[s+i]+=a*e*g*Math.sin(2*PI*f*u)}}};
// a soft wooden key, like a toy xylophone; and the chime
const key=(o,at,f,g,d=.11)=>bell(o,at,f,g,d,[[1,1,1],[3.9,.12,.25]]);
const chime=(o,at,f,g,d=.42)=>bell(o,at,f,g,d,[[1,1,1],[2,.22,.5],[3,.06,.3]]);
const ALL={
 truck:[3.4,o=>{drive(o,.01,.95,[[0,42],[1,62]],[[0,.12],[1,.55]],1);drive(o,.95,1.35,[[0,44],[.3,46],[1,19]],[[0,.55],[.6,1],[1,1]],1);drive(o,2.3,.85,[[0,17],[1,16]],[[0,1],[1,.8]],.8);horn(o,2.55,.22)}],
 school_bell:[2,o=>[[0,659],[.33,523],[.66,587],[.99,392]].forEach(([t,f])=>chime(o,.01+t,f,.8))],
 ouch:[.8,o=>{tap(o,.004,'food',2,2,1.4);key(o,.12,523,.6,.07);key(o,.23,494,.6,.07);key(o,.34,392,.7,.22)}],
 giggle:[.8,o=>[659,784,659,784,880].forEach((f,k)=>key(o,.005+k*.085,f,.6+.05*k,.06))]};
const SEEDS={truck:2538,school_bell:3089,ouch:2441,giggle:2604};
const ear=x=>{const y=bq(bq(x,'high',320),'high',200);return rms(y)};
const LEVEL=-39,RAISE={truck:10,school_bell:13,ouch:10,giggle:10};  // dB. The game plays effects 10 dB lower
for(const id in ALL){sd=SEEDS[id];const[len,f]=ALL[id],o=E(len);f(o);const z=bq(bq(o,'low',6000),'high',75),q=Math.round(.03*R);for(let i=0;i<q;i++)z[z.length-1-i]*=i/q;const g=Math.min(10**((LEVEL-5)/20)/rms(bq(bq(z,'high',2600),'high',2600)),10**((LEVEL+5)/20)/rms(z),10**(LEVEL/20)/ear(z),10**((LEVEL+16)/20)/pk(z));wav(z.map(v=>v*g*10**(RAISE[id]/20)),new URL('../assets/sounds/'+id+'.wav',import.meta.url))}

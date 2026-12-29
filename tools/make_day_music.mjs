// The music while kids are served, three and a half minutes long: assets/sounds/music_service.wav.
//   node tools/make_day_music.mjs
import fs from 'fs';import*as I from'./sound_kit.mjs';const{R,TAU,E,N,rnd,rng,noise,bq,env,mix,norm,fade,Desk}=I;
const OUT=new URL('../assets/sounds/',import.meta.url),up=(n,s)=>N(n)*2**(s/12),memo=new Map(),M=(k,f)=>memo.has(k)?memo.get(k):(memo.set(k,f()),memo.get(k));
// a string: a burst of noise that goes round; the harder it is plucked the brighter it is
function str(hz,len,bright,t60,pos){const D=R/hz-.5,n=Math.floor(D-.2),fr=D-n,ap=(1-fr)/(1+fr),line=new Float32Array(n),ex=bq(bq(noise((n+16)/R),'low',bright),'low',bright*1.6),k=Math.max(1,Math.round(n*pos));let m=0;for(let i=0;i<n;i++)m+=ex[i+8]/n;for(let i=0;i<n;i++)line[i]=ex[i+8]-m;const c=line.slice();for(let i=0;i<n;i++)line[i]=c[i]-.9*c[(i+n-k)%n];
 const g=10**(-3/(hz*t60)),s=.5,o=E(len);let p=0,l=0,ax=0,ay=0;for(let i=0;i<o.length;i++){const a=line[p];o[i]=a;const f=g*((1-s)*a+s*l);l=a;const y=ap*f+ax-ap*ay;ax=f;ay=y;line[p]=y;p=p+1==n?0:p+1}return o}
const box=(x,l)=>{const o=x.slice();for(const[h,q,g]of l)mix(o,bq(x,'band',h,q),g);return o};
const STEEL=[[108,4,1.1],[212,5,1.3],[405,4,.9],[640,3,1.0],[950,2.5,.9],[2300,1.2,.35]],NYLON=[[102,4,1.4],[205,5,1.5],[330,4,.7],[560,3,.4]];
const pluck=(hz,len,vel,nylon,v=0)=>M([hz.toFixed(1),len.toFixed(2),vel,nylon,v].join(),()=>{const b=nylon?1100+1700*vel:1700+3600*vel,t=(nylon?1.9:1.5)*(hz>600?.75:1);let x=str(hz,len+.08,b,t,nylon?.24:.11+.03*v);mix(x,str(hz*1.0007,len+.08,b*.8,t*.55,.3),.45);norm(x);const c=noise(.012);mix(x,env(bq(c,'band',nylon?900:2600,.8),t=>Math.exp(-t/.0022)),nylon?.1:.22*vel);return norm(fade(bq(box(x,nylon?NYLON:STEEL),'high',80),.07))});
// slides into a note and shakes it
const bend=(x,from,dv,rate=5.6)=>{const o=new Float32Array(x.length);let p=0;for(let i=0;i<o.length;i++){const t=i/R,k=p|0,f=p-k;o[i]=(x[k]||0)*(1-f)+(x[k+1]||0)*f;p+=2**((from*Math.exp(-t/.022)+dv*Math.sin(TAU*rate*t)*Math.min(1,Math.max(0,(t-.13)/.2)))/12)}return o};
const bass=(hz,len,v=0)=>M(['b',hz|0,len.toFixed(2),v].join(),()=>{const x=norm(str(hz,len+.1,620,1.7,.2));mix(x,E(len+.1).map((_,i)=>{const t=i/R;return Math.sin(TAU*hz*t*(1+.004*Math.exp(-t/.04)))*Math.min(1,t/.012)*Math.exp(-t/.5)}),.75);mix(x,norm(env(bq(noise(.05),'low',480),t=>Math.exp(-t/.009))),.3);return norm(fade(bq(box(x,[[95,3,.6],[180,3,.4]]),'low',2100),.08))});
const swish=k=>M('sw'+k,()=>norm(env(bq(bq(noise(.32),'high',1900),'low',5600),t=>Math.sin(Math.PI*Math.min(1,t/.32))**2)));
const P=m=>m.split('|').map(b=>b.trim().split(/\s+/).map(p=>{const[n,d]=p.split(':');return[n,+d]})),even=(t,b)=>k=>t+k*b;let kk=0;const K=()=>kk=(kk+1)%4,h=(s=.005)=>rng(-s,s),v=()=>rng(.85,1.05);
const swung=(x,s)=>{const f=x%1;return Math.floor(x)+(f<.5?f*2*s:s+(f-.5)*2*(1-s))};
const play=(tune,w,b0,SW,f)=>tune.forEach((bar,i)=>{let b=0;for(const[n,d]of bar){if(n!='-'){const a=w(b0+i*4+swung(b,SW)),e=w(b0+i*4+swung(b+d,SW));f(n,a+h(),e-a,i,b,d)}b+=d}});
// --- the swing: a walking bass, a soft guitar and a low vibraphone ---
const V={C6:['C3','G2',['C4','E4','G4','A4']],Cm:['C3','G2',['C4','Eb4','G4','A4']],Em:['E2','B2',['B3','D4','E4','G4']],G6:['G2','D3',['B3','E4','G4','B4']],Am:['A2','E3',['C4','G4','A4','C5']],D7:['D3','A2',['C4','F#4','A4','C5']],E7:['E2','B2',['B3','D4','G#4','B4']],A7:['A2','E3',['C#4','G4','A4','C#5']]};
const air=(d,w,b0,bars,SW,g)=>{for(let i=0;i<bars*4;i++){d.put(w(b0+i)-.05,swish(K()),g*v(),.15,.12);if(i%2)d.put(w(b0+i+SW),swish(K()),g*.5*v(),.15,.1)}};
const low=(d,g,semi)=>(n,a,l)=>d.put(a+.012,I.vibes(up(n,semi),1.4),g*v(),-.15,.3);
// two chords in a bar are written C,D
const walk=(d,ch,w,b0,semi)=>ch.forEach((c,i)=>{const two=c.split(',');for(let k=0;k<4;k++){const[r,f]=V[two[two.length>1&&k>1?1:0]],t=w(b0+i*4+k),l=w(b0+i*4+k+1)-t;d.put(t+h(.004),bass(up([r,f,r,f][k],semi+(k==2&&two.length<2?12:0)),l*1.1),(k%2?.42:.56)*v(),0,.05)}});
const comp=(d,ch,w,b0,SW,semi,g)=>ch.forEach((c,i)=>{const two=c.split(',');for(const[q,l]of i%2?[[1,.3],[2+SW,.5]]:[[SW,.5],[3,.3]]){const top=V[two[two.length>1&&q>=2?1:0]][2];top.forEach((n,j)=>d.put(w(b0+i*4+q)+j*.006+h(.003),pluck(up(n,semi),l,.42,1,j%2),g*v(),-.3,.16))}});
const DA=['G6 G6 C6 C6 G6 E7 Am,D7 G6'.split(' '),P('D5:1 B4:.5 D5:1.5 G5:1|-:2 E5:1 D5:1|E5:1 C5:.5 E5:1.5 A5:1|-:2 G5:1 E5:1|D5:1 B4:.5 D5:1.5 G5:1|G#5:1.5 E5:.5 D5:2|C5:1 E5:1 D5:1 F#4:1|G4:2 -:2'),P('-:4|B4:1 A4:1 G4:2|-:4|C5:1 B4:1 A4:2|-:4|-:4|-:4|-:2 D5:1 E5:1')],
 DB=['C6 Cm G6 E7 A7 A7 Am D7'.split(' '),P('E5:1.5 G5:.5 A5:2|G5:1 D#5:1 C5:2|D5:1.5 E5:.5 G5:2|G#5:1 E5:1 B4:2|C#5:1.5 E5:.5 G5:2|E5:1 C#5:1 A4:2|C5:1 E5:1 A5:2|F#5:1 D5:1 -:2')];
const SA=['G6 Em C6 D7 G6 Em Am,D7 G6'.split(' '),P('D5:3 B4:1|G5:3 E5:1|E5:1.5 D5:.5 C5:2|A4:3 -:1|D5:3 B4:1|G5:2 B5:2|A5:1 E5:1 F#5:1 D5:1|G5:3 -:1')],
 SB=['C6 Cm G6 G6 A7 A7 Am D7'.split(' '),P('G5:2 E5:2|D#5:2 C5:2|D5:3 E5:1|D5:1 B4:3|C#5:2 E5:2|G5:3 E5:1|C5:2 E5:2|D5:3 -:1')];
// `sings`: the parts where the vibraphone plays; in the others it rests
const vib=(d,g)=>(n,a,l)=>d.put(a+h(),I.vibes(N(n),1.7),g*v(),.12,.3),ny=(d,g)=>(n,a,l)=>d.put(a+.006,pluck(N(n),Math.min(l*1.25,1.8),.58,1,2),g*v(),-.1,.26);
const swing=(name,bpm,semi,parts,sings,bright=false)=>{const b=60/bpm,len=32*parts.length*b,d=new Desk(len+2.5),w=even(0,b),SW=.67;parts.forEach(([ch,m,says],i)=>{walk(d,ch,w,i*32,semi);comp(d,ch,w,i*32,SW,semi,bright?.17:.15);air(d,w,i*32,8,SW,.045);if(sings[i]&&bright){play(m,w,i*32,SW,vib(d,.34));if(says)play(says,w,i*32,SW,ny(d,.34))}else if(sings[i]){play(m,w,i*32,SW,low(d,.36,semi));play(m,w,i*32,SW,low(d,.13,semi-12))}});write(d,name,len,true)};
function write(d,name,len,wrap){d.room(.78,.8);let L=I.bq(d.L,'high',38),Q=I.bq(d.Rr,'high',38);const n=Math.round(len*R);if(wrap)for(const b of[L,Q])for(let i=n;i<b.length;i++)b[i-n]+=b[i];let e=0;for(let i=0;i<n;i++)e+=(L[i]**2+Q[i]**2)/2;const g=.13/Math.sqrt(e/n);const o=new Float32Array(n*2);let G=1;for(let i=0;i<n;i++){const p=Math.max(Math.abs(L[i]),Math.abs(Q[i]))*g,w=p>.75?.75/p:1;G=w<G?w:G+(w-G)*.0002;o[2*i]=L[i]*g*G;o[2*i+1]=Q[i]*g*G}
 let pk=0,bad=0;for(const x of o){pk=Math.max(pk,Math.abs(x));if(!Number.isFinite(x))bad++}console.log(name,len.toFixed(2)+'s','peak',pk.toFixed(2),'bad',bad);const RT=32000,c=Math.floor(n*RT/R),b=Buffer.alloc(44+c*4);b.write('RIFF');b.writeUInt32LE(36+c*4,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(2,22);b.writeUInt32LE(RT,24);b.writeUInt32LE(RT*4,28);b.writeUInt16LE(4,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(c*4,40);
 for(const s of[0,1]){const x=new Float32Array(n);for(let i=0;i<n;i++)x[i]=o[2*i+s];const y=I.bq(I.bq(x,'low',14000),'low',14000);for(let i=0;i<c;i++){const p=i*R/RT,q=p|0,u=p-q;b.writeInt16LE(Math.round(Math.max(-1,Math.min(1,y[q]*(1-u)+y[(q+1)%n]*u))*32767),44+i*4+s*2)}}
 fs.writeFileSync(new URL(name+'.wav',OUT),b);console.log(name,(c/RT).toFixed(1)+' s')}
// --- the bossa ---
const VB={Dm:['D3','A2',['F3','C4','E4','A4']],G7:['G2','D3',['F3','B3','E4','A4']],C:['C3','G2',['E3','B3','D4','G4']],A7:['A2','E3',['G3','C#4','F4','A#4']],Fm:['F2','C3',['Ab3','Eb4','G4','C5']],Bb:['Bb2','F2',['Ab3','D4','G4','C5']],D7:['D3','A2',['F#3','C4','E4','A4']]};
const BA='Dm G7 C A7 Dm G7 C C'.split(' '),BB='Fm Bb C A7 D7 D7 Dm G7'.split(' ');const T0='A5:1.5 F5:.5 E5:.5 F5:1.5|E5:2.5 D5:.5 B4:1|G5:1.5 E5:.5 D5:.5 E5:1.5|C#5:3 -:1|F5:1.5 D5:.5 C5:.5 D5:1.5|B4:2.5 D5:.5 F5:1|E5:4|',
 UA=P(T0+'-:2 G5:1 G#5:1'),UA2=P(T0+'-:4'),UB=P('Ab5:1.5 G5:.5 F5:.5 Ab5:1.5|C6:2 Bb5:1 Ab5:1|G5:1.5 E5:.5 B5:2|A5:2 G5:1 E5:1|F#5:1.5 E5:.5 A5:2|F#5:2 E5:1 D5:1|F5:1 A5:1 C6:1 A5:1|B5:2 G5:2');
function bband(d,ch,w,b0,{full=1,stop=1e9}={}){ch.forEach((c,i)=>{const[r,f,top]=VB[c],W=b=>w(b0+i*4+b);if(W(0)>=stop)return;for(const[b,n,l]of[[0,r,1.3],[1.5,r,.45],[2,f,1.3],[3.5,f,.45]])d.put(W(b)+h(),bass(N(n),l*(W(1)-W(0))),(b%1?.36:.56)*v(),0,.05);
  for(const b of i%2?[0,1.5,2.5]:[0,1,2.5,3.5])top.forEach((n,j)=>d.put(W(b)+j*.002+h(.004),pluck(N(n),b%1?.42:.3,.42,1,j%2),.24*(b%1?1:.85)*v(),-.35,.18));
  if(full){for(let b=0;b<4;b+=.5)d.put(W(b)+h(.004),I.shaker(K()),(b%1?.04:.07)*v(),.45,.1);for(const b of i%2?[1,2.5]:[0,1.5,3])d.put(W(b)+h(.003),I.rim(),.085*v(),.28,.28);for(const b of[0,1.5,2,3.5])d.put(W(b),I.kick(),.14,0,.02)}})}
const nl=(d,g=.6)=>(n,a,l,i,b,dd)=>{let x=pluck(N(n),Math.min(l*1.2,1.8),.62,1,2);x=bend(x,dd>=1.5?-.9:0,dd>=1.5?.16:.05,5);d.put(a+.008,x,g*v(),.1,.28)},vb=(d,g=.26)=>(n,a,l)=>d.put(a+h(),I.vibes(N(n),1.7),g*v(),.25,.35);
const bossa=(bpm)=>{const b=60/bpm,len=128*b,d=new Desk(len+3),w=even(0,b);[UA,UA2,UB,UA2].forEach((t,i)=>{bband(d,i==2?BB:BA,w,i*32,{full:i>0});play(t,w,i*32,.5,i==1?vb(d,.34):nl(d));if(i==2)play(t,w,i*32,.5,vb(d,.15));if(i==3)play(t,w,i*32,.5,vb(d,.14))});write(d,'music_calm',len,true)};

const gt=(d,g,s=0,pan=-.1)=>(n,a,l,i,b,dd)=>{let x=pluck(up(n,s),Math.min(l*1.25,1.9),.55,1,2);if(dd>=1.5)x=bend(x,-.6,.12,5);d.put(a+.006,x,g*v(),pan,.26)};
const vb2=(d,g,s=0,pan=.12)=>(n,a)=>d.put(a+h(),I.vibes(up(n,s),1.6),g*v(),pan,.3);
const song=(name,bpm,s,SW,parts,o)=>{const b=60/bpm,len=32*parts.length*b,d=new Desk(len+2.5),w=even(0,b);parts.forEach((p,i)=>{const at=i*32,ch=p.ch.split(' ');walk(d,ch,w,at,s);comp(d,ch,w,at,SW,s,o.comp);if(o.air)air(d,w,at,8,SW,o.air);for(const[m,f]of p.play(d))play(P(m),w,at,SW,f)});write(d,name,len,true)};
const Fa='G6 Em C6 D7 G6 Em Am,D7 G6',Fb='C6 Cm G6 G6 A7 A7 Am D7';
const fm='D5:3 B4:1|G5:3 E5:1|E5:1.5 D5:.5 C5:2|A4:3 -:1|D5:3 B4:1|G5:2 B5:2|A5:1 E5:1 F#5:1 D5:1|G5:3 -:1',fb='G5:2 E5:2|D#5:2 C5:2|D5:3 E5:1|D5:1 B4:3|C#5:2 E5:2|G5:3 E5:1|C5:2 E5:2|D5:3 -:1';
// F with answers from the guitar in the held notes
const fans='-:3 D5:.5 E5:.5|-:3 B4:.5 D5:.5|-:4|-:1 C5:1 D5:1 F#5:1|-:3 D5:.5 E5:.5|-:4|-:4|-:1 B4:.5 D5:.5 E5:1 D5:1',fbn='-:4|-:4|-:1 G4:1 B4:1 -:1|-:2 D5:1 E5:1|-:4|-:1 A4:1 C#5:1 -:1|-:4|-:1 F#5:1 E5:1 C5:1';

// F sung by the guitar, the vibraphone only colours the ends of the phrases
const fv='-:4|-:4|-:4|-:2 F#5:1 A5:1|-:4|-:4|-:4|-:2 B5:2',fvb='-:4|-:2 G5:2|-:4|-:2 G5:1 B5:1|-:4|-:4|-:4|-:2 A5:2';

const Da='G6 G6 C6 C6 G6 E7 Am,D7 G6',Db='C6 Cm G6 E7 A7 A7 Am D7';
const dm='D5:1 B4:.5 D5:1.5 G5:1|-:2 E5:1 D5:1|E5:1 C5:.5 E5:1.5 A5:1|-:2 G5:1 E5:1|D5:1 B4:.5 D5:1.5 G5:1|G#5:1.5 E5:.5 D5:2|C5:1 E5:1 D5:1 F#4:1|G4:2 -:2',da='-:4|B4:1 A4:1 G4:2|-:4|C5:1 B4:1 A4:2|-:4|-:4|-:4|-:2 D5:1 E5:1',dmb='E5:1.5 G5:.5 A5:2|G5:1 D#5:1 C5:2|D5:1.5 E5:.5 G5:2|G#5:1 E5:1 B4:2|C#5:1.5 E5:.5 G5:2|E5:1 C#5:1 A4:2|C5:1 E5:1 A5:2|F#5:1 D5:1 -:2';
// D slower and lower, softer

// D where guitar and vibraphone take turns


Object.assign(V,{Bm:['B2','F#2',['A3','D4','F#4','A4']]});
// each part has its own voices and its own accompaniment: full, without the walking bass, or only bass and tune
const long=(name,bpm,s,SW,parts)=>{const b=60/bpm,len=32*parts.length*b,d=new Desk(len+2.5),w=even(0,b);parts.forEach((p,i)=>{const at=i*32,ch=p.ch.split(' '),k=p.k||'full';
 if(k!='open')walk(d,ch,w,at,s);else ch.forEach((c,i)=>{const two=c.split(',');for(const q of[0,2]){const[r]=V[two[two.length>1&&q?1:0]],t=w(at+i*4+q);d.put(t+h(.004),bass(up(r,s),(w(at+i*4+q+2)-t)*.95),.5*v(),0,.05)}});if(k!='bare')comp(d,ch,w,at,SW,s,k=='open'?.21:.14);if(k=='full')air(d,w,at,8,SW,.036);for(const[m,f]of p.play(d))play(P(m),w,at,SW,f)});write(d,name,len,true)};
const T={F1a:['G6 E7 Am D7 G6 E7 Am,D7 G6','B4:2 D5:2|E5:3 B4:1|C5:2 E5:1 C5:1|A4:4|B4:2 D5:2|G#5:3 E5:1|E5:1 C5:1 A4:1 F#4:1|G4:3 -:1'],F1b:['C6 D7 Bm E7 Am D7 G6 D7','E5:3 G5:1|F#5:2 A5:2|D5:3 F#5:1|E5:4|C5:2 E5:2|D5:1 C5:1 A4:2|B4:3 D5:1|C5:2 -:2'],
F2a:['G6 C6 G6 D7 G6 C6 D7 G6','G5:3 D5:1|E5:4|D5:2 B4:2|A4:4|G5:3 D5:1|E5:2 C5:2|A4:1 C5:1 F#5:1 E5:1|D5:3 -:1'],F2b:['Em A7 D7 G6 Em A7 D7 D7','E5:2 G5:2|C#5:4|D5:2 F#5:2|B4:4|G5:2 E5:2|C#5:3 E5:1|D5:3 A4:1|D5:3 -:1'],
F3a:['Am D7 G6 Em Am D7 G6 G6','C5:3 E5:1|D5:2 A4:2|B4:3 D5:1|G4:4|C5:3 E5:1|F#5:2 D5:2|G5:4|-:4'],F3b:['C6 Cm G6 E7 Am D7 G6 D7','G5:3 E5:1|D#5:4|D5:3 B4:1|G#4:2 B4:2|C5:2 A4:2|F#4:2 A4:2|G4:4|-:4'],
D1a:['G6 E7 Am D7 G6 E7 Am,D7 G6','B4:.5 D5:.5 G5:1 -:2|G#5:1 E5:.5 D5:1.5 -:1|C5:.5 E5:.5 A5:1 -:2|F#5:1 D5:.5 C5:1.5 -:1|B4:.5 D5:.5 G5:1 B5:1 G5:1|G#5:1 E5:1 D5:2|C5:1 E5:1 F#5:1 D5:1|G5:2 -:2'],D1b:['C6 C6 G6 G6 A7 A7 D7 D7','E5:1 G5:.5 E5:1.5 C5:1|-:2 A5:1 G5:1|D5:1 G5:.5 D5:1.5 B4:1|-:4|C#5:1 E5:.5 C#5:1.5 A4:1|-:2 G5:1 E5:1|F#5:1 A5:.5 F#5:1.5 D5:1|-:4'],
D2a:['C6 D7 G6 Em C6 D7 G6 G6','G5:1.5 E5:.5 C5:2|A5:1.5 F#5:.5 D5:2|B5:1 G5:1 D5:1 B4:1|E5:3 -:1|G5:1.5 E5:.5 C5:2|F#5:1 A5:1 C6:1 A5:1|G5:3 -:1|-:4'],D2b:['Am D7 Bm E7 Am D7 G6 D7','E5:1 C5:1 A4:1 C5:1|D5:1.5 F#5:.5 A5:2|D5:1 B4:1 F#4:1 B4:1|E5:1.5 G#5:.5 B5:2|C6:1 A5:1 E5:1 C5:1|D5:1 F#5:1 A5:1 F#5:1|G5:2 D5:2|-:4']};
const L=(s,g=.35)=>d=>low(d,g,s),G=(s,g=.48)=>d=>gt(d,g,s,.05),B=(s,g=.31)=>d=>vb2(d,g,s);
const part=(ch,m,k,...vs)=>({ch,k,play:d=>vs.map(v=>Array.isArray(v)?[v[0],v[1](d)]:[m,v(d)])});
const all={
F(){const s=-4,p=(n,k,...v)=>part(T[n][0],T[n][1],k,...v);long('music_service',101,s,.67,[
 part(Fa,fm,'full',L(s)),part(Fb,fb,'full',L(s),[fbn,G(s,.28)]),part(Fa,fm,'full',G(s),[fv,L(s,.22)]),
 p('F1a','bare',B(s)),p('F1b','full',L(s)),p('F1a','full',G(s)),
 p('F3a','open',L(s)),p('F3b','open',G(s)),
 p('F2a','full',B(s)),p('F2b','full',G(s)),part(Fa,fm,'full',L(s),[fans,G(s,.28)])])}};
all.F();

// The music of the game, only plucked and struck instruments: assets/sounds/music_calm.wav and music_rush.wav, make_day_music.mjs for the third, tools/make_sounds.mjs for the rest.
//   node tools/make_music.mjs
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
const slap=()=>M('slap'+(rnd()*3|0),()=>norm(env(bq(noise(.05),'band',1300,.7),t=>Math.exp(-t/.007))));
const bass=(hz,len,v=0)=>M(['b',hz|0,len.toFixed(2),v].join(),()=>{const x=norm(str(hz,len+.1,620,1.7,.2));mix(x,E(len+.1).map((_,i)=>{const t=i/R;return Math.sin(TAU*hz*t*(1+.004*Math.exp(-t/.04)))*Math.min(1,t/.012)*Math.exp(-t/.5)}),.75);mix(x,norm(env(bq(noise(.05),'low',480),t=>Math.exp(-t/.009))),.3);return norm(fade(bq(box(x,[[95,3,.6],[180,3,.4]]),'low',2100),.08))});
const brushTap=k=>M('bt'+k,()=>{const o=env(bq(bq(noise(.16),'high',1100),'low',6500),t=>Math.min(1,t/.004)*Math.exp(-t/.035));mix(o,E(.16).map((_,i)=>Math.sin(TAU*205*i/R)*Math.exp(-i/R/.03)),.35);return norm(o)}),swish=k=>M('sw'+k,()=>norm(env(bq(bq(noise(.32),'high',1900),'low',5600),t=>Math.sin(Math.PI*Math.min(1,t/.32))**2)));
const P=m=>m.split('|').map(b=>b.trim().split(/\s+/).map(p=>{const[n,d]=p.split(':');return[n,+d]})),even=(t,b)=>k=>t+k*b;let kk=0;const K=()=>kk=(kk+1)%4,h=(s=.005)=>rng(-s,s),v=()=>rng(.85,1.05);
const swung=(x,s)=>{const f=x%1;return Math.floor(x)+(f<.5?f*2*s:s+(f-.5)*2*(1-s))};
const play=(tune,w,b0,SW,f)=>tune.forEach((bar,i)=>{let b=0;for(const[n,d]of bar){if(n!='-'){const a=w(b0+i*4+swung(b,SW)),e=w(b0+i*4+swung(b+d,SW));f(n,a+h(),e-a,i,b,d)}b+=d}});
// --- the swing ---
const V={G6:['G2','D3',['B3','E4','G4','B4']],Gd:['G#2','D3',['B3','F4','G#4','B4']],Am:['A2','E3',['C4','G4','A4','C5']],D7:['D3','A2',['C4','F#4','A4','C5']],E7:['E2','B2',['B3','D4','G#4','B4']],B7:['B2','F#2',['A3','D#4','F#4','B4']],A7:['A2','E3',['C#4','G4','A4','C#5']]};
const CA='G6 G6 Gd Am,D7 Am D7 G6,E7 Am,D7'.split(' '),CA2='G6 G6 Gd Am,D7 Am D7 G6,D7 G6'.split(' '),CB='B7 B7 E7 E7 A7 A7 D7 D7'.split(' ');
const A0='D5:.5 E5:.5 G5:1.5 E5:.5 D5:1|B4:1 D5:2 -:1|D5:.5 F5:.5 G#5:1.5 F5:.5 D5:1|C5:1 A4:2 -:1|C5:.5 D5:.5 E5:1.5 G5:.5 E5:1|F#5:1 C5:2 -:1|';
const TA=P(A0+'B4:.5 D5:.5 G5:.5 B5:.5 G#5:1 E5:1|A5:.5 G5:.5 E5:.5 C5:.5 D5:1 -:1'),TA2=P(A0+'B4:.5 D5:.5 G5:.5 A5:.5 B5:1 A5:1|G5:2 -:2'),
 TB=P('D#5:.5 F#5:.5 B5:1.5 A5:.5 F#5:1|D#5:1 F#5:1 A5:1 -:1|G#5:1.5 E5:.5 B4:1 D5:1|E5:3 -:1|C#5:.5 E5:.5 A5:1.5 G5:.5 E5:1|C#5:1 E5:1 G5:1 -:1|F#5:.5 G5:.5 F#5:.5 E5:.5 D5:1 C5:1|D5:.5 D#5:.5 E5:.5 F5:.5 F#5:1 -:1');
function band(d,ch,w,b0,{semi=0,SW=.62,hot=0,soft=0,breaks=[]}={}){ch.forEach((c,i)=>{const two=c.split(','),brk=breaks.includes(i);for(let k=0;k<4;k++){const nm=two[two.length>1&&k>1?1:0],[r,f,top]=V[nm],t=w(b0+i*4+k),l=w(b0+i*4+k+1)-t;if(brk&&k>0)continue;
  if(k%2==0){const n=k==0||two.length>1?r:f;d.put(t+h(.004),bass(up(n,semi),l*(soft?1.8:1.5)),.66*v(),0,.05)}else if(hot||(i%4==3&&k==3)){d.put(t+h(.004),bass(up(k==1?f:r,semi)*(k==3?2**(-1/12):1),l*.9),.42,0,.05)}
  // two guitars: long-ish on 1 and 3, dry on 2 and 4
  for(const[g,pan,late]of soft?[[1,-.25,0]]:[[1,-.55,0],[.8,.55,.009]]){const dry=k%2==1;top.forEach((n,j)=>d.put(t+late+j*(dry?.0035:.007)+h(.003),pluck(up(n,semi),dry?.075:Math.min(.19,l*.6),dry?.85:.5,0,g<1?1:0),(dry?.2:.14)*g*v(),pan,.1));if(dry)d.put(t+late,slap(),.13*g,pan,.1)}
  if(!soft){if(k%2)d.put(t+h(.003),brushTap(K()),(hot?.26:.17)*v(),.12,.12);d.put(t-.05,swish(K()),.045*v(),.12,.1);if(k%2)d.put(w(b0+i*4+k+SW),brushTap(K()),.07*v(),.12,.1);if(hot){d.put(t,I.kick(),.26,0,.03);for(const q of[SW])d.put(w(b0+i*4+k+q),brushTap(K()),.14,.12,.1)}}}})}
// a guitarist: slides up to strong notes, shakes the long ones, plays some an octave apart
const lead=(d,{semi=0,g=.55,pan=.08,oct=0,vel=.8,wet=.2,third=0}={})=>(n,a,l,i,b,dd)=>{const strong=b%1==0&&dd>=1,hz=up(n,semi);const one=(z,q,p)=>{let x=pluck(z,Math.min(Math.max(l*1.15,.16),1.3),vel,0,2);if(strong||dd>=1)x=bend(x,strong?-1.1:0,dd>=1.5?.22:.08);d.put(a,x,q*(b%2==0?1:.88)*v(),p,wet)};one(hz,g,pan);if(oct)one(hz/2,g*.6,pan-.1);if(third){const deg={G:-3,A:-3,B:-4,C:-3,D:-3,E:-4,F:-3}[n[0]];one(hz*2**(deg/12),g*.55,-pan-.2)}
 if(dd==1.5&&vel>.6)d.put(a-.045,pluck(hz*2**(-2/12),.05,.7,0,2),g*.4,pan,wet)};
const xy=(d,semi,g)=>(n,a)=>d.put(a,I.xylo(up(n,semi+12)),g*v(),.4,.25);
const END=(d,t,semi=0)=>{['G2','B3','E4','G4','B4','D5'].forEach((n,j)=>d.put(t+j*.018,j?pluck(up(n,semi),1.7,.7,0,1):bass(up(n,semi),1.5),j?.3:.7,-.4+j*.14,.3));d.put(t,brushTap(0),.3,.1,.2)};
function write(d,name,len,wrap){d.room(.78,.8);let L=I.bq(d.L,'high',38),Q=I.bq(d.Rr,'high',38);const n=Math.round(len*R);if(wrap)for(const b of[L,Q])for(let i=n;i<b.length;i++)b[i-n]+=b[i];let e=0;for(let i=0;i<n;i++)e+=(L[i]**2+Q[i]**2)/2;const g=.13/Math.sqrt(e/n);const o=new Float32Array(n*2);let G=1;for(let i=0;i<n;i++){const p=Math.max(Math.abs(L[i]),Math.abs(Q[i]))*g,w=p>.75?.75/p:1;G=w<G?w:G+(w-G)*.0002;o[2*i]=L[i]*g*G;o[2*i+1]=Q[i]*g*G}
 let pk=0,bad=0;for(const x of o){pk=Math.max(pk,Math.abs(x));if(!Number.isFinite(x))bad++}console.log(name,len.toFixed(2)+'s','peak',pk.toFixed(2),'bad',bad);const RT=32000,c=Math.floor(n*RT/R),b=Buffer.alloc(44+c*4);b.write('RIFF');b.writeUInt32LE(36+c*4,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(2,22);b.writeUInt32LE(RT,24);b.writeUInt32LE(RT*4,28);b.writeUInt16LE(4,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(c*4,40);
 for(const s of[0,1]){const x=new Float32Array(n);for(let i=0;i<n;i++)x[i]=o[2*i+s];const y=I.bq(I.bq(x,'low',14000),'low',14000);for(let i=0;i<c;i++){const p=i*R/RT,q=p|0,u=p-q;b.writeInt16LE(Math.round(Math.max(-1,Math.min(1,y[q]*(1-u)+y[(q+1)%n]*u))*32767),44+i*4+s*2)}}
 fs.writeFileSync(new URL(name+'.wav',OUT),b);console.log(name,(c/RT).toFixed(1)+' s')}
const swing=(bpm,semi,hot)=>{const b=60/bpm,len=(hot?32:64)*4*b,d=new Desk(len+2.5),w=even(0,b),SW=bpm>220?.58:.62,L=[TA,TA2,TB,TA2],C=[CA,CA2,CB,CA2];
 for(let c=0;c<(hot?1:2);c++)L.forEach((t,i)=>{const at=(c*32+i*8)*4;band(d,C[i],w,at,{semi,SW,hot:hot||(c==1&&i==2),breaks:i==2?[7]:[]});
  if(c==0)play(t,w,at,SW,lead(d,{semi,oct:hot?1:0,third:i==3&&!hot?1:0,g:.56}));else if(i==0){play(P('G5:.5 F#5:.5 G5:.5 B5:.5 D6:1 B5:1|G5:.5 E5:.5 D5:.5 B4:.5 D5:1 -:1|F5:.5 E5:.5 F5:.5 G#5:.5 B5:1 G#5:1|A5:.5 E5:.5 C5:.5 A4:.5 F#5:1 -:1|E5:.5 D#5:.5 E5:.5 G5:.5 C6:1 A5:1|F#5:.5 A5:.5 C6:.5 A5:.5 F#5:1 D5:1|B5:.5 G5:.5 D5:.5 B4:.5 G#5:.5 B5:.5 D6:1|C6:.5 A5:.5 E5:.5 C5:.5 F#5:1 -:1'),w,at,SW,lead(d,{semi,g:.54}))}
  else if(i==1){play(P('D6:1 -:.5 B5:.5 G5:1 -:1|E5:.5 G5:.5 B5:.5 D6:.5 E6:1 D6:1|D6:1 -:.5 B5:.5 G#5:1 -:1|C6:.5 B5:.5 A5:.5 G5:.5 F#5:1 D5:1|C5:.5 E5:.5 A5:.5 C6:.5 E6:1 C6:1|D6:.5 C6:.5 A5:.5 F#5:.5 D5:1 -:1|G5:.5 B5:.5 D6:.5 B5:.5 A5:.5 F#5:.5 D5:1|G5:1 D5:1 G4:1 -:1'),w,at,SW,lead(d,{semi,g:.52}))}
  else play(t,w,at,SW,lead(d,{semi,third:1,g:.54}));
  if(c==1&&i>1||hot)play(t,w,at,SW,xy(d,semi,hot?.13:.1))});write(d,hot?'music_rush':'music_service',len,true)};
// --- the bossa ---
const VB={Dm:['D3','A2',['F3','C4','E4','A4']],G7:['G2','D3',['F3','B3','E4','A4']],C:['C3','G2',['E3','B3','D4','G4']],A7:['A2','E3',['G3','C#4','F4','A#4']],Fm:['F2','C3',['Ab3','Eb4','G4','C5']],Bb:['Bb2','F2',['Ab3','D4','G4','C5']],D7:['D3','A2',['F#3','C4','E4','A4']]};
const BA='Dm G7 C A7 Dm G7 C C'.split(' '),BB='Fm Bb C A7 D7 D7 Dm G7'.split(' ');const T0='A5:1.5 F5:.5 E5:.5 F5:1.5|E5:2.5 D5:.5 B4:1|G5:1.5 E5:.5 D5:.5 E5:1.5|C#5:3 -:1|F5:1.5 D5:.5 C5:.5 D5:1.5|B4:2.5 D5:.5 F5:1|E5:4|',
 UA=P(T0+'-:2 G5:1 G#5:1'),UA2=P(T0+'-:4'),UB=P('Ab5:1.5 G5:.5 F5:.5 Ab5:1.5|C6:2 Bb5:1 Ab5:1|G5:1.5 E5:.5 B5:2|A5:2 G5:1 E5:1|F#5:1.5 E5:.5 A5:2|F#5:2 E5:1 D5:1|F5:1 A5:1 C6:1 A5:1|B5:2 G5:2');
function bband(d,ch,w,b0,{full=1,stop=1e9}={}){ch.forEach((c,i)=>{const[r,f,top]=VB[c],W=b=>w(b0+i*4+b);if(W(0)>=stop)return;for(const[b,n,l]of[[0,r,1.3],[1.5,r,.45],[2,f,1.3],[3.5,f,.45]])d.put(W(b)+h(),bass(N(n),l*(W(1)-W(0))),(b%1?.36:.56)*v(),0,.05);
  for(const b of i%2?[0,1.5,2.5]:[0,1,2.5,3.5])top.forEach((n,j)=>d.put(W(b)+j*.002+h(.004),pluck(N(n),b%1?.42:.3,.42,1,j%2),.24*(b%1?1:.85)*v(),-.35,.18));
  if(full){for(let b=0;b<4;b+=.5)d.put(W(b)+h(.004),I.shaker(K()),(b%1?.04:.07)*v(),.45,.1);for(const b of i%2?[1,2.5]:[0,1.5,3])d.put(W(b)+h(.003),I.rim(),.085*v(),.28,.28);for(const b of[0,1.5,2,3.5])d.put(W(b),I.kick(),.14,0,.02)}})}
const nl=(d,g=.6)=>(n,a,l,i,b,dd)=>{let x=pluck(N(n),Math.min(l*1.2,1.8),.62,1,2);x=bend(x,dd>=1.5?-.9:0,dd>=1.5?.16:.05,5);d.put(a+.008,x,g*v(),.1,.28)},vb=(d,g=.26)=>(n,a,l)=>d.put(a+h(),I.vibes(N(n),1.7),g*v(),.25,.35);
const bossa=(bpm)=>{const b=60/bpm,len=128*b,d=new Desk(len+3),w=even(0,b);[UA,UA2,UB,UA2].forEach((t,i)=>{bband(d,i==2?BB:BA,w,i*32,{full:i>0});play(t,w,i*32,.5,i==1?vb(d,.34):nl(d));if(i==2)play(t,w,i*32,.5,vb(d,.15));if(i==3)play(t,w,i*32,.5,vb(d,.14))});write(d,'music_calm',len,true)};
for(const make of[()=>swing(240,2,1),()=>bossa(126)]){memo.clear();I.reseed(23);make()}

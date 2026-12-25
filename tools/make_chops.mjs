// Cutting, computed: a carrot that breaks fibre by fibre under a blade, then the blade stops on a maple board lying on a worktop.
import fs from'fs';const R=48000,PI=Math.PI;let sd=11;const rnd=()=>{sd|=0;sd=sd+0x6D2B79F5|0;let t=Math.imul(sd^sd>>>15,1|sd);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296},rng=(a,b)=>a+(b-a)*rnd();
const E=s=>new Float64Array(Math.round(s*R));
// all the ways a wooden plate bends (wood: ten times stiffer along the grain), and how fast each one dies
const plate=(a,b,h,Ex,Ey,G,rho,loss,held,top)=>{const Dx=Ex*h**3/12,Dy=Ey*h**3/12,H=G*h**3/6+.3*Dy,l=[];for(let m=1;m<40;m++)for(let n=1;n<40;n++){const f=PI/2*Math.sqrt((Dx*(m/a)**4+2*H*(m*n/a/b)**2+Dy*(n/b)**4)/(rho*h));if(f<top&&f>70)l.push([f*(1+(rnd()-.5)*.03),m,n,PI*f*loss+held])}return l};
const BOARD=[...plate(.36,.25,.02,11e9,1.1e9,.9e9,690,.055,115,7000),...plate(.47,.33,.02,11e9,1.1e9,.9e9,690,.05,85,7000)],TOP=plate(1.4,.62,.03,5e9,4e9,1.4e9,720,.1,80,1500);
// a push F(t) somewhere on it -> what the air hears
const ring=(modes,F,x,y,X,Y,tilt)=>{const o=new Float64Array(F.length);for(const[f,m,n,d]of modes){const w=2*PI*f/R,r=Math.exp(-d/R),c=2*r*Math.cos(w),g=Math.sin(PI*m*x)*Math.sin(PI*n*y)*Math.sin(PI*m*X)*Math.sin(PI*n*Y)*(f/400)**tilt;let p=0,q=0;for(let i=0;i<F.length;i++){const v=F[i]*Math.sin(w)*g+c*p-r*r*q;q=p;p=v;o[i]+=v}}return o};
const bq=(x,k,f,q=.7)=>{const w=2*PI*f/R,c=Math.cos(w),a=Math.sin(w)/2/q,b=k=='low'?[(1-c)/2,1-c,(1-c)/2]:k=='high'?[(1+c)/2,-1-c,(1+c)/2]:[a,0,-a],A=1+a,y=new Float64Array(x.length);let x1=0,x2=0,y1=0,y2=0;for(let i=0;i<x.length;i++){const v=(b[0]*x[i]+b[1]*x1+b[2]*x2+2*c*y1-(1-a)*y2)/A;x2=x1;x1=x[i];y2=y1;y1=v;y[i]=v}return y};
const pk=x=>x.reduce((m,v)=>Math.max(m,Math.abs(v)),1e-9),add=(o,x,g)=>{for(let i=0;i<x.length&&i<o.length;i++)o[i]+=x[i]*g};
const push=(F,at,ms,g)=>{const n=Math.round(ms/1000*R),s=Math.round(at*R);for(let i=0;i<n&&s+i<F.length;i++)F[s+i]+=g*Math.sin(PI*i/n)**1.5};
export const chop=({crunch=1,hard=1,len=.34}={})=>{const o=E(len),F=E(len),K=E(len),hit=.004,x=rng(.38,.62),y=rng(.35,.6);
 // the carrot: hundreds of small breaks, more and more, the last ones the biggest
 let t=.002;while(crunch&&t<hit){const u=t/hit,a=(1-rnd()*.995)**-.42*.12*(.35+.65*u);push(K,t,rng(.12,.42),a*(rnd()<.5?-1:1));t+=-Math.log(1-rnd()*.999)/(900+2600*u)}
 // the blade stops on the board, tip first and then the rest of its edge
 push(F,hit,rng(.6,.8)/hard,1);push(F,hit+rng(.0025,.005),rng(1,1.4)/hard,rng(.35,.55));push(F,hit+rng(.013,.02),1.5/hard,rng(.1,.2));
 const all=new Float64Array(F.length);add(all,F,1);add(all,K,.35*crunch);
 const b=ring(BOARD,all,x,y,.31,.42,.75);add(b,ring(BOARD,all,x+rng(.08,.16),y+rng(.1,.22),.62,.3,.75),.8);const w=ring(TOP,bq(F,'low',500),.4,.45,.3,.6,.1);add(o,b,1/pk(b));add(o,w,.6/pk(w));
 const c=bq(bq(bq(K,'high',700),'low',3000),'low',4200);add(o,c,crunch*.42/pk(c));
 // the kitchen around: a few walls, then a very short tail
 const src=bq(bq(o,'low',2600),'high',160),wet=E(len);for(const[d,g]of[[.0043,.2],[.0079,-.15],[.0121,.13],[.0178,.1],[.0236,-.08]]){const s=Math.round(d*R);for(let i=s;i<wet.length;i++)wet[i]+=src[i-s]*g}
 const ir=[];for(let i=0;i<170;i++){const d=.02+.16*rnd();ir.push([Math.round(d*R),(rnd()*2-1)*.05*Math.exp(-d/.045)])}for(const[s,g]of ir)for(let i=s;i<wet.length;i++)wet[i]+=src[i-s]*g;add(o,wet,1);
 const z=bq(o,'high',85),n=Math.round(.05*R);for(let i=0;i<n;i++)z[z.length-1-i]*=i/n;return z};
export const wav=(x,f)=>{const b=Buffer.alloc(44+x.length*2);b.write('RIFF');b.writeUInt32LE(36+x.length*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(R,24);b.writeUInt32LE(R*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(x.length*2,40);x.forEach((v,i)=>b.writeInt16LE(Math.round(Math.max(-1,Math.min(1,v))*32767),44+i*2));fs.writeFileSync(f,b)};
const row=E(2.3);let at=.05;for(let k=0;k<7;k++){const c=chop({crunch:0,hard:rng(.85,1.05)});const g=.3/pk(c)*rng(.82,1);wav(c.map(v=>v*g),new URL(`../assets/sounds/chop_${k+1}.wav`,import.meta.url));const s=Math.round(at*R);for(let i=0;i<c.length&&s+i<row.length;i++)row[s+i]+=c[i]*g;at+=rng(.255,.3)}


// The cooks' hands, all of one skin. Writes a JSON that tools/make_hands.gd turns into assets/hand_left.res and hand_right.res, or fist_….
//   node tools/make_hands.mjs OUT.json open|fist|under|around|pan
import fs from 'fs';
const[,,OUT,STYLE='open']=process.argv;
const sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],len=a=>Math.hypot(...a);
const cone=(a,b,ra,rb)=>p=>{const pa=sub(p,a),ba=sub(b,a),h=Math.max(0,Math.min(1,dot(pa,ba)/dot(ba,ba)));return len([pa[0]-ba[0]*h,pa[1]-ba[1]*h,pa[2]-ba[2]*h])-(ra+(rb-ra)*h)};
const melt=(a,b,k)=>{const h=Math.max(k-Math.abs(a-b),0)/k;return Math.min(a,b)-h*h*k/4};
const chain=(pts,rs)=>{const parts=pts.slice(1).map((q,i)=>cone(pts[i],q,rs[i],rs[i+1]));return p=>Math.min(...parts.map(f=>f(p)))};
// arms hang toward -y, the thumb is in front (-z), the palm looks at -x: a right hand
const curve=(pts,rs,n=7)=>{const at=(l,u)=>{const x=l.map(p=>p.slice());for(let k=x.length-1;k>0;k--)for(let i=0;i<k;i++)for(let q=0;q<x[i].length;q++)x[i][q]+=(x[i+1][q]-x[i][q])*u;return x[0]};const us=[...Array(n+1)].map((_,i)=>i/n);return[us.map(u=>at(pts,u)),us.map(u=>at(rs.map(r=>[r]),u)[0])]};
const long=l=>l.slice(1).reduce((s,p,i)=>s+len(sub(p,l[i])),0);
const FISTED=STYLE!='open',wrist=(STYLE=='under'||STYLE=='around')?cone([0,.1,0],[.008,.05,0],.043,.03):cone([0,.1,0],[0,.045,0],.045,.036),thick=chain((STYLE=='under'||STYLE=='around')?[[.011,.06,0],[.016,.03,-.002]]:FISTED?[[.002,.06,-.002],[.004,.03,-.006]]:[[.002,.06,-.002],[.003,.022,-.01],[.003,-.012,-.004]],[.034,.0235,.0195]); // and the thick of the hand
// open: every finger starts at the wrist and runs through the palm: [knuckle z, tip z, how far down, thickness]
const OPEN=()=>({fingers:[[-.0275,-.041,.034,.0138],[-.009,-.0138,.043,.0144],[.01,.0155,.0415,.0141],[.0275,.0415,.031,.0129]].map(([k,e,l,r])=>curve([[0,.066,k*.3],[.005,.03,k*1.15],[.005,.0,k*1.1],[.004,-l*.5,e*.95],[-.008,-l*.88,e*1.04],[-.016,-l,e*.98]],[.026,.0255,.0215,r*1.08,r*1.03,r*.92],10)),
 thumb:curve([[0,.058,-.008],[-.002,.036,-.036],[-.006,.016,-.058],[-.014,-.001,-.06]],[.027,.024,.0178,.0152],8),melt:.007});
// closed around a bar that lies along z, at x -.02, y -.004: each finger has two parts, a little bent, and one joint; the thumb comes over them.
// Fingers and thumb are as long as those of the open hand: `most`
const eased=(pts,rs,most)=>{let l=pts.map((p,i)=>[...p,rs[i]]);for(let k=0;k<2;k++){const o=[l[0]];for(let i=0;i<l.length-1;i++)for(const u of[.27,.73])o.push(l[i].map((x,q)=>x+(l[i+1][q]-x)*u));l=[...o,l.at(-1)]}
 const o=[l[0]];let far=0;for(let i=1;i<l.length;i++){const d=len(sub(l[i],l[i-1]));if(far+d>=most){const u=(most-far)/d;o.push(l[i-1].map((x,q)=>x+(l[i][q]-x)*u));far=most;break}far+=d;o.push(l[i])}
 console.log('closed',far.toFixed(4),'open',most.toFixed(4));return[o.map(p=>p.slice(0,3)),o.map(p=>p[3])]};
const FIST=()=>{const open=OPEN();return{fingers:[[-.0355,.0127],[-.012,.0133],[.012,.013],[.0345,.0119]].map(([z,r],i)=>eased([[0,.066,z*.3],[.004,.034,z*.85],[.006,.01,z*.97],[.004,-.008,z],[-.007,-.024,z*1.03],[-.026,-.031,z*1.04],[-.05,-.03,z*1.03]],[.026,.0225,r*1.16,r*1.06,r*1.04,r,r*.95],long(open.fingers[i][0]))),
 thumb:eased([[0,.058,-.008],[-.004,.045,-.034],[-.02,.034,-.052],[-.038,.016,-.055],[-.05,-.004,-.05]],[.027,.0222,.018,.0166,.0152],long(open.thumb[0])),melt:.004}};
// under a plate: the fingers side by side, cupped a little, the thumb over its rim, which is at x -.018 and goes down to y .008
const UNDER=(cupped=true)=>{const open=OPEN();return{fingers:[[-.031,.0127],[-.0105,.0133],[.0105,.013],[.0305,.0119]].map(([z,r],i)=>eased(cupped?[[.006,.066,z*.3],[.008,.034,z*.9],[.005,.01,z],[.003,-.018,z*1.02],[.002,-.045,z*1.02],[.001,-.09,z]]:[[.006,.066,z*.3],[.013,.034,z*.9],[.0165,.01,z],[.02,-.018,z*1.02],[.0235,-.045,z*1.02],[.0245,-.09,z]],[.026,.0205,r*1.14,r*1.05,r,r*.94],long(open.fingers[i][0]))),
 thumb:eased([[.006,.062,-.012],[-.002,.046,-.03],[-.021,.029,-.038],[-.0425,.013,-.027],[-.0475,-.006,-.002],[-.0455,-.02,.022]],[.025,.019,.0158,.0145,.0138,.013],long(open.thumb[0])*1.02),melt:.006}};
// on the side of a round dish: as under a plate, but the fingers follow its curve
const AROUND=()=>{const s=UNDER(false),bow=p=>{const y=Math.max(0,.03-p[1]);return[p[0]-y*y/(2*.15)-y*.06-.014*Math.max(0,Math.min(1,(.066-p[1])/.036)),p[1],p[2]]};return{fingers:s.fingers.map(([l,r])=>[l.map(bow),r]),thumb:s.thumb,melt:s.melt}};
// on a straight round handle that goes ahead, across the palm: the fingers bend around it side by side, as far as they reach, the thumb lies on top.
// at: s along it, a around it: 0 = the palm, 90 = under, 180 = the other side, -90 = on top. Nothing of the hand is ever in the handle: `bar`
const LEAN=.85,BAR=.0125,AXIS=[-.034,.018,0],AHEAD=[0,-Math.sin(LEAN),-Math.cos(LEAN)],TOP=[0,Math.cos(LEAN),-Math.sin(LEAN)];
const bar=cone(AXIS.map((x,q)=>x-AHEAD[q]*.032),AXIS.map((x,q)=>x+AHEAD[q]*.2),BAR,BAR);
const PAN=()=>{const open=OPEN(),at=(s,a,R)=>{const c=Math.cos(a*Math.PI/180)*R,d=-Math.sin(a*Math.PI/180)*R;return[AXIS[0]+c,AXIS[1]+AHEAD[1]*s+TOP[1]*d,AXIS[2]+AHEAD[2]*s+TOP[2]*d]};
 return{fingers:[[.034,.0125],[.0115,.013],[-.011,.0127],[-.032,.0117]].map(([s,r],i)=>{const k=at(s,0,BAR+r+.011);return eased([[0,.066,k[2]*.3],[.003,Math.max(k[1]+.014,.036),k[2]*.9],at(s,18,BAR+r+.009),at(s,55,BAR+r+.004),at(s,95,BAR+r+.001),at(s,135,BAR+r),at(s,172,BAR+r),at(s,i==3?195:205,BAR+r)],[.026,.0215,r*1.14,r*1.08,r*1.04,r,r*.98,r*.93],long(open.fingers[i][0]))}),
 thumb:eased([[0,.058,-.008],[-.006,.05,-.028],at(.012,-80,BAR+.017),at(.036,-97,BAR+.0155),at(.06,-103,BAR+.0148)],[.027,.0215,.0175,.0158,.0146],long(open.thumb[0])),melt:.004}};
const s=STYLE=='fist'?FIST():STYLE=='under'?UNDER():STYLE=='around'?AROUND():STYLE=='pan'?PAN():OPEN();
const fingers=s.fingers.map(l=>chain(...l)),thumb=chain(...s.thumb);
const shape=p=>{let d=melt(wrist(p),thick(p),.025),f=1;for(const g of fingers)f=melt(f,g(p),s.melt);return melt(melt(d,f,.012),thumb(p),['open','under','around'].includes(STYLE)?.02:.009)};
const clear=(d,p)=>STYLE=='pan'?Math.max(d,.0006-bar(p)):d;
// surface nets
const H=.0036,lo=[-.11,-.125,-.1],n=[50,65,53].map(x=>x+1),at=(i,j,k)=>i+n[0]*(j+n[1]*k),V=new Float32Array(n[0]*n[1]*n[2]);
for(let k=0;k<n[2];k++)for(let j=0;j<n[1];j++)for(let i=0;i<n[0];i++)V[at(i,j,k)]=shape([lo[0]+i*H,lo[1]+j*H,lo[2]+k*H]);
// the whole of it rubbed smooth, so that no join shows
{const sg=.003/H,m=Math.ceil(sg*3),w=[...Array(2*m+1)].map((_,i)=>Math.exp(-((i-m)**2)/(2*sg*sg))),W=w.reduce((x,y)=>x+y);for(const[ax,st]of[[0,1],[1,n[0]],[2,n[0]*n[1]]]){const F=V.slice();for(let k=0;k<n[2];k++)for(let j=0;j<n[1];j++)for(let i=0;i<n[0];i++){const c=[i,j,k][ax],o=at(i,j,k);let e=0;for(let q=-m;q<=m;q++)e+=w[q+m]*F[o+(Math.max(0,Math.min(n[ax]-1,c+q))-c)*st];V[o]=e/W}}
 for(let k=0;k<n[2];k++)for(let j=0;j<n[1];j++)for(let i=0;i<n[0];i++)V[at(i,j,k)]=clear(V[at(i,j,k)],[lo[0]+i*H,lo[1]+j*H,lo[2]+k*H])}
const field=p=>{const g=p.map((x,q)=>Math.max(0,Math.min(n[q]-1.001,(x-lo[q])/H))),c=g.map(Math.floor),u=g.map((x,q)=>x-c[q]);let e=0;for(const k of[0,1])for(const j of[0,1])for(const i of[0,1])e+=V[at(c[0]+i,c[1]+j,c[2]+k)]*(i?u[0]:1-u[0])*(j?u[1]:1-u[1])*(k?u[2]:1-u[2]);return e};
const id=new Map(),pts=[],tris=[];const C=[[0,0,0],[1,0,0],[0,1,0],[1,1,0],[0,0,1],[1,0,1],[0,1,1],[1,1,1]],ED=[[0,1],[2,3],[4,5],[6,7],[0,2],[1,3],[4,6],[5,7],[0,4],[1,5],[2,6],[3,7]];
for(let k=0;k<n[2]-1;k++)for(let j=0;j<n[1]-1;j++)for(let i=0;i<n[0]-1;i++){const v=C.map(c=>V[at(i+c[0],j+c[1],k+c[2])]);if(v.every(x=>x>0)||v.every(x=>x<=0))continue;let m=[0,0,0],c=0;for(const[a,b]of ED)if((v[a]>0)!=(v[b]>0)){const t=v[a]/(v[a]-v[b]);for(let q=0;q<3;q++)m[q]+=C[a][q]+(C[b][q]-C[a][q])*t;c++}let p=[i,j,k].map((x,q)=>lo[q]+(x+m[q]/c)*H);
 id.set(at(i,j,k),pts.length);pts.push(p)}
const grad=(p,e=.0012)=>{const g=[0,1,2].map(q=>{const a=[...p],b=[...p];a[q]+=e;b[q]-=e;return field(a)-field(b)}),l=len(g)||1;return g.map(x=>x/l)};
for(const p of pts)for(let r=0;r<3;r++){const d=field(p),g=grad(p,.004);for(let q=0;q<3;q++)p[q]-=g[q]*d} // exactly on it
const quad=(a,b,c,d,flip)=>{const q=[a,b,c,d].map(x=>id.get(x));if(q.some(x=>x===undefined))return;const[w,x,y,z]=flip?[q[3],q[2],q[1],q[0]]:q;tris.push(w,x,y,w,y,z)};
for(let k=1;k<n[2]-1;k++)for(let j=1;j<n[1]-1;j++)for(let i=1;i<n[0]-1;i++){const o=V[at(i,j,k)]>0;
 if(o!=(V[at(i+1,j,k)]>0))quad(at(i,j-1,k-1),at(i,j,k-1),at(i,j,k),at(i,j-1,k),!o);
 if(o!=(V[at(i,j+1,k)]>0))quad(at(i-1,j,k-1),at(i-1,j,k),at(i,j,k),at(i,j,k-1),!o);
 if(o!=(V[at(i,j,k+1)]>0))quad(at(i-1,j-1,k),at(i,j-1,k),at(i,j,k),at(i-1,j,k),!o)}
// Godot wants them clockwise seen from outside
{let s=0;for(let t=0;t<tris.length;t+=3){const[a,b,c]=[0,1,2].map(q=>pts[tris[t+q]]),u=sub(b,a),v=sub(c,a),x=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];s+=dot(x,grad(a))>0?1:-1}if(s>0)for(let t=0;t<tris.length;t+=3)[tris[t],tris[t+1]]=[tris[t+1],tris[t]];console.log(STYLE,'points',pts.length,'triangles',tris.length/3,'same way',Math.abs(s)/(tris.length/3))}
const r=x=>+x.toFixed(5);fs.writeFileSync(OUT,JSON.stringify({points:pts.flat().map(r),normals:pts.map(p=>grad(p,(STYLE=='under'||STYLE=='around')?.011:.006)).flat().map(r),triangles:tris}));

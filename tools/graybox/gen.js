// Generates Luau build chunks for the compound graybox from the plan's SHEETS data.
// Plan (x,z) -> world (x-CX, z-CZ); Y as in the plan.
const fs=require('fs');
const SP=__dirname;
const html=fs.readFileSync(process.argv[2],'utf8');
const a=html.indexOf('const r=(x0');
const end=html.indexOf('\n];',html.indexOf('const SHEETS'));
const SH=eval(html.slice(a,end+3)+';SHEETS');
const W=361,H=300,CX=W/2,CZ=H/2;
const OCT=[[92,96],[180,96],[200,116],[200,192],[180,212],[92,212],[72,192],[72,116]];
const BLD=[[4,36],[268,36],[268,232],[220,280],[4,280]];

const COL={money:[86,166,86],social:[200,110,170],weapon:[205,85,75],exec:[85,115,205],vehicle:[45,160,170],
 util:[175,160,125],circ:[205,210,215],secure:[205,140,70],core:[95,110,130],outdoor:[120,175,100],
 tower:[75,90,108],road:[72,78,86],spare:[245,245,245],plate:[70,120,200],marker:[245,200,40],conv:[40,40,40],rail:[30,30,30]};
const LV={S00:{y:0,h:0,f:'Site'},S04:{y:-24,h:23,f:'B1 Bunker'},S01:{y:0,h:19,f:'G Ground'},S02:{y:20,h:19,f:'F2 Upper'},S03:{y:40,h:0,f:'Roof'}};
const TALL={T1:48,T2:48,T3:48,Watchtower:60,Gatehouse:10,'Stair house':12,Skybridge:12};
const SKIP={S00:['HQ building','Yard','East lot'],S02:['Yard (open below)'],S03:['Yard (open)']};
const NOWALL=new Set(['outdoor','road']);

const out={};const push=(lv,s)=>(out[lv]=out[lv]||[]).push(s);
const f=n=>+n.toFixed(3);
const isRect=p=>p.length==4&&p[0][1]==p[1][1]&&p[1][0]==p[2][0]&&p[2][1]==p[3][1]&&p[3][0]==p[0][0];
const bbox=p=>{const xs=p.map(q=>q[0]),zs=p.map(q=>q[1]);return[Math.min(...xs),Math.min(...zs),Math.max(...xs),Math.max(...zs)]};
// P|lv|model|name|x0|y0|z0|x1|y1|z1|rgb|transp|collide  (axis-aligned box in plan coords)
const box=(lv,m,n,x0,y0,z0,x1,y1,z1,c,t=0,cc=1)=>push(lv,['P',m,n,x0,y0,z0,x1,y1,z1,c.join(','),t,cc].join('|'));
// R|lv|model|name|cx|cy|cz|len|h|thick|angleDeg|rgb  (rotated wall)
const rwall=(lv,m,n,cx,cy,cz,len,h,th,ang,c)=>push(lv,['R',m,n,f(cx),f(cy),f(cz),f(len),f(h),th,'_',f(ang),c.join(',')].join('|'));
// T|lv|model|name|ax|az|bx|bz|cx|cz|top|thick|rgb
const tri=(lv,m,n,A,B,C,top,th,c)=>push(lv,['T',m,n,A[0],A[1],B[0],B[1],C[0],C[1],top,th,c.join(',')].join('|'));
// L|lv|model|text|x|y|z|w|d|sub
const label=(lv,m,t,x,y,z,w,d,sub)=>push(lv,['L',m,t,f(x),f(y),f(z),f(w),f(d),sub].join('|'));
// A|lv|model|kind|level|x0-x1|z0-z1|size
const attr=(lv,m,k,lvl,b)=>push(lv,['A',m,k,lvl,`${b[0]}-${b[2]}`,`${b[1]}-${b[3]}`,`${b[2]-b[0]} x ${b[3]-b[1]}`].join('|'));

function pip(pt,poly){let c=false;for(let i=0,j=poly.length-1;i<poly.length;j=i++){const[xi,zi]=poly[i],[xj,zj]=poly[j];if((zi>pt[1])!=(zj>pt[1])&&pt[0]<(xj-xi)*(pt[1]-zi)/(zj-zi)+xi)c=!c}return c}
function area(p){let s=0;for(let i=0;i<p.length;i++){const[a,b]=p[i],[c,d]=p[(i+1)%p.length];s+=a*d-c*b}return s/2}
function earclip(p){p=p.slice();if(area(p)<0)p.reverse();const T=[];let guard=0;
 while(p.length>3&&guard++<500){for(let i=0;i<p.length;i++){const A=p[(i+p.length-1)%p.length],B=p[i],C=p[(i+1)%p.length];
  const cr=(B[0]-A[0])*(C[1]-A[1])-(B[1]-A[1])*(C[0]-A[0]);if(cr<=0){if(cr==0){p.splice(i,1);break}continue}
  if(p.some(q=>q!==A&&q!==B&&q!==C&&pipTri(q,A,B,C)))continue;T.push([A,B,C]);p.splice(i,1);break}}
 if(p.length==3)T.push(p);return T}
function pipTri(P,A,B,C){const s=(p,q,r)=>(p[0]-r[0])*(q[1]-r[1])-(q[0]-r[0])*(p[1]-r[1]);const d1=s(P,A,B),d2=s(P,B,C),d3=s(P,C,A);return !((d1<0||d2<0||d3<0)&&(d1>0||d2>0||d3>0))}

// Floor slab for a polygon (optionally RING-with-OCT hole), top at y.
function floor(lv,m,p,hole,top,th,c,name='Floor'){
 if(hole){const[x0,z0,x1,z1]=bbox(p);
  box(lv,m,name,x0,top-th,z0,x1,top,96,c);box(lv,m,name,x0,top-th,212,x1,top,z1,c);
  box(lv,m,name,x0,top-th,96,72,top,212,c);box(lv,m,name,200,top-th,96,x1,top,212,c);
  [[[72,96],[92,96],[72,116]],[[180,96],[200,96],[200,116]],[[200,192],[200,212],[180,212]],[[72,192],[92,212],[72,212]]].forEach(t=>tri(lv,m,name,...t,top,th,c));
  return}
 if(isRect(p)){const[x0,z0,x1,z1]=bbox(p);box(lv,m,name,x0,top-th,z0,x1,top,z1,c);return}
 // orthogonal part as rect cells + triangles via ear clipping
 earclip(p).forEach(t=>tri(lv,m,name,...t,top,th,c));
}

// Walls inset inside the polygon, with door gaps on axis-aligned edges.
const T=0.5;
function walls(lv,m,p,y,h,c,doors){
 for(let i=0;i<p.length;i++){const A=p[i],B=p[(i+1)%p.length];const dx=B[0]-A[0],dz=B[1]-A[1],L=Math.hypot(dx,dz);
  let nx=-dz/L,nz=dx/L;const mid=[(A[0]+B[0])/2,(A[1]+B[1])/2];if(!pip([mid[0]+nx*.2,mid[1]+nz*.2],p)){nx=-nx;nz=-nz}
  if(dx!=0&&dz!=0){// diagonal
   const cx=mid[0]+nx*T/2,cz=mid[1]+nz*T/2,ang=Math.atan2(dz,dx)*180/Math.PI;rwall(lv,m,'Wall',cx,y+h/2,cz,L,h,T,ang,c);continue}
  const hor=dz==0,line=hor?A[1]:A[0],lo=Math.min(hor?A[0]:A[1],hor?B[0]:B[1]),hi=Math.max(hor?A[0]:A[1],hor?B[0]:B[1]);
  const gaps=doors.filter(d=>hor?(d.z0==line&&d.z1==line):(d.x0==line&&d.x1==line)).map(d=>[Math.max(lo,Math.min(hor?d.x0:d.z0,hor?d.x1:d.z1)),Math.min(hi,Math.max(hor?d.x0:d.z0,hor?d.x1:d.z1)),d.t,d.base??0]).filter(g=>g[1]>g[0]).sort((a,b)=>a[0]-b[0]);
  const seg=(s0,s1,y0,y1,n)=>{if(s1-s0<=0||y1-y0<=0)return;
   const off=line+(hor?nz:nx)*T;const a0=Math.min(line,off),a1=Math.max(line,off);
   if(hor)box(lv,m,n,s0,y0,a0,s1,y1,a1,c);else box(lv,m,n,a0,y0,s0,a1,y1,s1,c)};
  let cur=lo;gaps.forEach(([g0,g1,t,base])=>{seg(cur,g0,y,y+h,'Wall');const dh=t=='roll'?14:10;
   seg(g0,g1,y,y+base,'Wall');seg(g0,g1,y+base+dh,y+h,'Lintel');cur=g1});seg(cur,hi,y,y+h,'Wall');
 }}

SH.forEach(s=>{const L=LV[s.id];const doors=s.doors||[];
 if(s.id=='S02')doors.push({x0:300,z0:54,x1:300,z1:66,t:'door'});
 s.rooms.forEach(rm=>{if((SKIP[s.id]||[]).includes(rm.n))return;
  const lv=L.f,m=rm.sn&&s.id=='S00'?rm.n:rm.n,c=COL[rm.k],b=bbox(rm.p);attr(lv,m,rm.k,lv,b);
  if(s.id=='S00'){
   if(NOWALL.has(rm.k)){floor(lv,m,rm.p,null,0.1,0.3,c);label(lv,m,rm.n,(b[0]+b[2])/2,0.15,(b[1]+b[3])/2,b[2]-b[0],b[3]-b[1],'');return}
   const h=TALL[rm.n]||10,dd=rm.n=='Watchtower'?[{x0:300,z0:54,x1:300,z1:66,t:'door',base:20},{x0:300,z0:70,x1:300,z1:80,t:'door'}]:rm.n=='Gatehouse'?[{x0:304,z0:266,x1:304,z1:276,t:'door'}]:[];
   floor(lv,m,rm.p,null,0.2,0.4,c);walls(lv,m,rm.p,0.2,h-0.2,c,dd);floor(lv,m,rm.p,null,h,1,c,'Roof');
   if(rm.n=='Watchtower'){floor(lv,m,rm.p,null,20,1,c,'Deck F2');floor(lv,m,rm.p,null,40,1,c,'Deck');}
   label(lv,m,rm.sn&&!rm.sn.includes('T1')?rm.sn:rm.n,(b[0]+b[2])/2,h+0.05,(b[1]+b[3])/2,b[2]-b[0],b[3]-b[1],`${b[2]-b[0]} x ${b[3]-b[1]}, ${h} tall`);return}
  const y=L.y;
  if(s.id=='S03'){
   if(rm.n=='Stair house'){floor(lv,m,rm.p,null,y,1,c);walls(lv,m,rm.p,y,12,c,doors);floor(lv,m,rm.p,null,y+12,1,c,'Roof')}
   else floor(lv,m,rm.p,null,y,1,c);
   label(lv,m,rm.n,rm.lx??(b[0]+b[2])/2,(rm.n=='Stair house'?y+12:y)+0.05,rm.lz??(b[1]+b[3])/2,Math.min(120,b[2]-b[0]),Math.min(60,b[3]-b[1]),rm.n=='Stair house'?'':`${b[2]-b[0]} x ${b[3]-b[1]}`);return}
  floor(lv,m,rm.p,rm.hole,y,1,rm.k=='outdoor'?COL.outdoor:c);
  if(!NOWALL.has(rm.k)&&!rm.hole){
   if(rm.n=='Skybridge'){box(lv,m,'Wall',268,y,54,300,y+12,54.5,c);box(lv,m,'Wall',268,y,65.5,300,y+12,66,c);floor(lv,m,rm.p,null,y+12,1,c,'Roof')}
   else walls(lv,m,rm.p,y,L.h,c,doors)}
  const lx=rm.hole?136:rm.lx??(b[0]+b[2])/2,lz=rm.hole?88:rm.lz??(b[1]+b[3])/2;
  label(lv,m,rm.n,lx,y+0.05,lz,rm.hole?140:Math.min(b[2]-b[0],rm.cut?44:999),rm.hole?14:Math.min(b[3]-b[1],rm.cut?40:999),rm.nodim?'':`${b[2]-b[0]} x ${b[3]-b[1]}${rm.cut?' (cut corner)':''}`);
 });
 // markers: fixtures, conveyors, pads
 const lv=L.f,my=(s.id=='S03'?L.y:L.y)+0.12;
 (s.fx||[]).forEach(fx=>{const[x0,z0,x1,z1]=bbox(fx.p);box(lv,'Markers',fx.t,x0,my-0.1,z0,x1,my+0.1,z1,COL.marker,0.25,0)});
 (s.conv||[]).forEach(cv=>cv.slice(1).forEach((q,i)=>{const[x0,z0]=cv[i],[x1,z1]=q;box(lv,'Markers','Conveyor',Math.min(x0,x1)-1,my-0.08,Math.min(z0,z1)-1,Math.max(x0,x1)+1,my+0.12,Math.max(z0,z1)+1,COL.conv,0,0)}));
 (s.pads||[]).forEach(p=>{const[x0,z0,x1,z1]=bbox(p);box(lv,'Markers','Spawn pad',x0,my-0.1,z0,x1,my+0.15,z1,[60,200,255],0,0)});
});
// Gallery railing on the yard edge (F2) and roof parapets
const rail=(lv,m,poly,y,h,c)=>{for(let i=0;i<poly.length;i++){const A=poly[i],B=poly[(i+1)%poly.length];const dx=B[0]-A[0],dz=B[1]-A[1],Ln=Math.hypot(dx,dz);rwall(lv,m,'Railing',(A[0]+B[0])/2,y+h/2,(A[1]+B[1])/2,Ln,h,0.5,Math.atan2(dz,dx)*180/Math.PI,c)}};
rail('F2 Upper','Gallery',OCT,20,3.5,COL.rail);
rail('Roof','Parapet',BLD,40,4,COL.core);
// the roof is open over the whole gallery ring (x 56-216, z 80-228): parapet on that edge, roof-slab side
[[55.5,79.5,216.5,80],[216,79.5,216.5,228.5],[55.5,228,216.5,228.5],[55.5,79.5,56,228.5]].forEach(q=>box('Roof','Parapet','Railing',q[0],40,q[1],q[2],44,q[3],COL.core));
// Perimeter wall with the south gate gap (x 268-300)
// south wall: walk-in entrance x 118-142 (in line with Reception) and the vehicle gate x 268-300
const pw=[[0,0,W,2],[0,0,2,H],[W-2,0,W,H],[0,H-2,118,H],[142,H-2,268,H],[300,H-2,W,H]];
box('Site','Perimeter wall','Entrance',118,-0.2,H-2,142,0.1,H,COL.outdoor);
pw.forEach(q=>box('Site','Perimeter wall','Wall',q[0],0,q[1],q[2],16,q[3],COL.tower));
attr('Site','Perimeter wall','tower','Site',[0,0,W,H]);

// Plot plate (blue) minus the bunker footprint, top at -0.1
const bunk=SH.find(s=>s.id=='S04').rooms.map(r=>bbox(r.p));
const xs=[...new Set([0,W,...bunk.flatMap(b=>[b[0],b[2]])])].sort((a,b)=>a-b),zs=[...new Set([0,H,...bunk.flatMap(b=>[b[1],b[3]])])].sort((a,b)=>a-b);
for(let j=0;j<zs.length-1;j++){let run=null;for(let i=0;i<xs.length-1;i++){const cx=(xs[i]+xs[i+1])/2,cz=(zs[j]+zs[j+1])/2;
 const inB=bunk.some(b=>cx>b[0]&&cx<b[2]&&cz>b[1]&&cz<b[3]);
 if(!inB){if(!run)run=[xs[i],xs[i+1]];else run[1]=xs[i+1]}else if(run){box('Site','Plot plate','Plate',run[0],-1.1,zs[j],run[1],-0.1,zs[j+1],COL.plate);run=null}}
 if(run)box('Site','Plot plate','Plate',run[0],-1.1,zs[j],run[1],-0.1,zs[j+1],COL.plate)}

const order=['Site','B1 Bunker','G Ground','F2 Upper','Roof'];
order.forEach(k=>fs.writeFileSync(`${SP}/gb_${k.split(' ')[0]}.txt`,out[k].join('\n')));
order.forEach(k=>console.log(k,out[k].length,'lines',out[k].join('\n').length,'bytes'));

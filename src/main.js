(()=>{'use strict';
const canvas=document.querySelector('#world'),ctx=canvas.getContext('2d',{alpha:false}),W=320,H=180;
const E=0,S=1,A=2,R=3,D=4,F=5,M=6;
const grid=new Uint8Array(W*H),life=new Uint8Array(W*H),variant=new Uint8Array(W*H),moved=new Uint8Array(W*H);
const colors={1:[[202,164,105],[215,181,125],[188,145,86],[226,198,147],[197,156,98]],2:[[83,132,145],[101,153,164],[72,117,132],[126,171,178]],3:[[111,119,108],[133,139,126],[151,153,137]],4:[[119,83,54],[145,103,66],[164,123,79]],5:[[218,112,62],[236,151,73],[190,78,49]],6:[[112,124,115],[133,143,131],[151,157,144]]};
const names={sand:S,water:A,stone:R,wood:D,fire:F,smoke:M};let material='sand',tool='brush',size=4,paused=false,drag=false,last=null,tick=0,frames=0,lastFps=performance.now();
const idx=(x,y)=>y*W+x,inside=(x,y)=>x>=0&&x<W&&y>=0&&y<H,at=(x,y)=>inside(x,y)?grid[idx(x,y)]:R;
function put(x,y,t){if(!inside(x,y))return;let i=idx(x,y);grid[i]=t;variant[i]=Math.random()*((colors[t]||[[0]]).length)|0;life[i]=t===F?28+(Math.random()*35|0):t===M?80+(Math.random()*80|0):0}
function swap(a,b){[grid[a],grid[b]]=[grid[b],grid[a]];[life[a],life[b]]=[life[b],life[a]];[variant[a],variant[b]]=[variant[b],variant[a]];moved[a]=moved[b]=1}
function clear(){grid.fill(0);life.fill(0);variant.fill(0)}
function brush(x,y,t){let r=size-1;for(let dy=-r;dy<=r;dy++)for(let dx=-r;dx<=r;dx++)if(dx*dx+dy*dy<=r*r+1&&inside(x+dx,y+dy)){let i=idx(x+dx,y+dy);if(t===E||grid[i]===E)put(x+dx,y+dy,t)}}
function line(a,b,t){let n=Math.max(Math.abs(a.x-b.x),Math.abs(a.y-b.y),1);for(let j=0;j<=n;j++)brush(Math.round(a.x+(b.x-a.x)*j/n),Math.round(a.y+(b.y-a.y)*j/n),t)}
function update(x,y){let i=idx(x,y),t=grid[i];if(!t||moved[i])return;let d=Math.random()<.5?-1:1,b=at(x,y+1);
if(t===S){if(b===E||b===A){swap(i,idx(x,y+1));return}if(at(x+d,y+1)===E||at(x+d,y+1)===A){swap(i,idx(x+d,y+1));return}if(at(x-d,y+1)===E||at(x-d,y+1)===A){swap(i,idx(x-d,y+1));return}}
if(t===A){if(b===E){swap(i,idx(x,y+1));return}if(at(x+d,y+1)===E){swap(i,idx(x+d,y+1));return}if(at(x-d,y+1)===E){swap(i,idx(x-d,y+1));return}let run=1+(Math.random()*5|0);for(let k=1;k<=run;k++){if(at(x+d*k,y)!==E)break;if(k===run){swap(i,idx(x+d*k,y));return}}}
if(t===F){if(at(x,y-1)===E&&Math.random()<.7){swap(i,idx(x,y-1));return}for(let [nx,ny] of [[x+1,y],[x-1,y],[x,y+1],[x,y-1]])if(at(nx,ny)===D&&Math.random()<.045)put(nx,ny,F);if(--life[i]<=0)put(x,y,Math.random()<.55?M:E)}
if(t===M){if(at(x,y-1)===E&&Math.random()<.65){swap(i,idx(x,y-1));return}if(at(x+d,y-1)===E&&Math.random()<.3){swap(i,idx(x+d,y-1));return}if(--life[i]<=0)put(x,y,E)}
}
function simulate(){moved.fill(0);for(let y=H-2;y>=1;y--){if(Math.random()<.5){for(let x=1;x<W-1;x++)update(x,y)}else for(let x=W-2;x>0;x--)update(x,y)}}
function scene(){// fixed chamber architecture and a starting test bed
for(let x=0;x<W;x++){put(x,H-3,R);put(x,H-2,R);put(x,H-1,R)}
for(let y=H-15;y<H-3;y++){put(34,y,R);put(285,y,R)}
for(let x=34;x<92;x++)put(x,H-15,R);for(let x=218;x<286;x++)put(x,H-15,R);
for(let x=125;x<194;x++)put(x,H-31,R);
for(let x=143;x<177;x++)for(let y=H-32;y<H-31;y++)put(x,y,E);
for(let x=48;x<82;x++)for(let y=H-19;y<H-15;y++)put(x,y,D);
for(let x=110;x<209;x++){let h=1+Math.floor(Math.sin(x*.19)*1.5+Math.random()*1.5);for(let j=0;j<h;j++)put(x,H-33-j,S)}
}
scene();
function render(){let im=ctx.createImageData(W,H),p=im.data;for(let y=0;y<H;y++)for(let x=0;x<W;x++){let i=idx(x,y),o=i*4,t=grid[i],c;if(!t){let wall=(x<4||x>W-5||y>H-4);let v=wall?43:((x*13+y*7)%17===0?29:24);c=wall?[63,68,57]:[v,v+5,v+1]}else{let base=colors[t][variant[i]%colors[t].length];c=base;if(t===A&&y%4===0)c=[base[0]+5,base[1]+7,base[2]+7];if(t===F&&life[i]%4===0)c=[245,177,91]}p[o]=c[0];p[o+1]=c[1];p[o+2]=c[2];p[o+3]=255}ctx.putImageData(im,0,0)}
function pos(e){let r=canvas.getBoundingClientRect();return{x:Math.max(0,Math.min(W-1,Math.floor((e.clientX-r.left)/r.width*W))),y:Math.max(0,Math.min(H-1,Math.floor((e.clientY-r.top)/r.height*H)))}}
function apply(p,erase=false){let t=erase||tool==='erase'?E:names[material];if(tool==='line'&&last&&drag)line(last,p,t);else brush(p.x,p.y,t);last=p}
canvas.addEventListener('pointerdown',e=>{drag=true;canvas.setPointerCapture(e.pointerId);last=pos(e);apply(last,e.button===2)});canvas.addEventListener('pointermove',e=>{if(drag)apply(pos(e),e.buttons===2)});for(let ev of ['pointerup','pointercancel'])canvas.addEventListener(ev,()=>{drag=false;last=null});canvas.addEventListener('contextmenu',e=>e.preventDefault());
canvas.addEventListener('wheel',e=>{e.preventDefault();size=Math.max(1,Math.min(12,size+(e.deltaY<0?1:-1)));document.querySelector('#size').value=size;document.querySelector('#sizeValue').value=size},{passive:false});
document.querySelectorAll('.material').forEach(b=>b.onclick=()=>choose(b.dataset.material));function choose(k){material=k;document.querySelectorAll('.material').forEach(b=>b.classList.toggle('active',b.dataset.material===k))}
document.querySelectorAll('.tool').forEach(b=>b.onclick=()=>{tool=b.dataset.tool;document.querySelectorAll('.tool').forEach(x=>x.classList.toggle('active',x===b))});
document.querySelector('#size').oninput=e=>{size=+e.target.value;document.querySelector('#sizeValue').value=size};
document.querySelector('#pause').onclick=()=>{paused=!paused;document.querySelector('#simState').textContent=paused?'SIMULATION PAUSED':'SIMULATION ACTIVE';document.querySelector('#pause').textContent=paused?'▶':'Ⅱ'};
document.querySelector('#reset').onclick=()=>{clear();scene();paused=false;document.querySelector('#simState').textContent='SIMULATION ACTIVE';document.querySelector('#pause').textContent='Ⅱ'};
window.addEventListener('keydown',e=>{if(e.target.matches('input'))return;if(e.code==='Space'){e.preventDefault();document.querySelector('#pause').click()}if('123456'.includes(e.key))choose(['sand','water','stone','wood','fire','smoke'][+e.key-1]);if(e.key.toLowerCase()==='b')document.querySelector('[data-tool=brush]').click();if(e.key.toLowerCase()==='e')document.querySelector('[data-tool=erase]').click();if(e.key.toLowerCase()==='l')document.querySelector('[data-tool=line]').click()});
function loop(now){if(!paused){simulate();simulate()}render();frames++;if(now-lastFps>1000){document.querySelector('#fps').textContent=frames;frames=0;lastFps=now;document.querySelector('#count').textContent=grid.reduce((a,v)=>a+(v!==0),0).toLocaleString('ru-RU')}tick++;requestAnimationFrame(loop)}render();requestAnimationFrame(loop);
})();
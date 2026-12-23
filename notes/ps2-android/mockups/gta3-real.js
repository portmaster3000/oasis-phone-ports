
// GRAND THEFT AUTO III, the launcher's script on the phone (2026-12-23). Layout and motion are the mock-up's; the rows are real.
const A=window.Android||{frame:n=>'gta3-frames/frame_'+n+'.jpg',get:k=>0,set:(k,v)=>{},play:m=>{},info:w=>'(on the phone)',snd:n=>false,saves:()=>'{"states":[],"card":[],"copies":[]}'};
const img=k=>A.frame(k);
const $=q=>document.querySelector(q),$$=q=>[...document.querySelectorAll(q)],S=$('#s');
function fit(){const k=Math.min(innerWidth/2340,innerHeight/1080);S.style.transform='scale('+k+')'}fit();onresize=fit;
$('#crowd').src=img('art6');$('#logo').src=img('logo');
// the loading-screen art panes, changed with a wipe on every tab change and every 7 s
const ART=['art2','art1','art3','art4','art5'].map(img);let ai=0;
function art(){$$('.pane div').forEach(d=>d.style.backgroundImage='url('+ART[ai]+')')}art();
function nextArt(){$$('.pane div').forEach(d=>d.classList.add('out'));setTimeout(()=>{ai=(ai+1)%ART.length;art();$$('.pane div').forEach(d=>d.classList.remove('out'))},800)}
// the HUD clock shows the phone's real time (the mock-up's money, health and stars were made up: gone until the save is read)
function clk(){const d=new Date();$('#clk').textContent=('0'+d.getHours()).slice(-2)+':'+('0'+d.getMinutes()).slice(-2)}clk();setInterval(clk,20000);
// SOUNDS: the game's own when the files are in the app's folder; a made tone while a file is missing.
let AC;function tone(f,d,v,ty){try{AC=AC||new AudioContext();const o=AC.createOscillator(),g=AC.createGain();o.type=ty||'square';o.frequency.setValueAtTime(f,AC.currentTime);g.gain.setValueAtTime(v||.04,AC.currentTime);g.gain.exponentialRampToValueAtTime(.0001,AC.currentTime+d);o.connect(g).connect(AC.destination);o.start();o.stop(AC.currentTime+d)}catch(e){}}
const snd=n=>{if(A.get('navsound')==1)return;if(!(A.snd&&A.snd(n)))tone(n=='ok'?300:n=='back'?420:700,n=='move'?.05:.12,.04)};
// TABS as the game's pause menu: [name, rows, how many rows can be chosen]. A row: [label, text or ()=>text, action] or [label, [choices], Settings.kt key].
const NY='Not built yet';
const T=[['Play',[['Continue',()=>A.info('quick'),'continue'],['New Game','','title'],['Memory card',()=>A.info('card')],['Card copies',()=>A.info('copies')],['Disc',()=>A.info('disc')]],2],
 ['Load',[['Load Game',"in the game's own menu",'title']],1],
 ['Scenes',[['Start at a mission',NY]],1],
 ['Cheats',[['Cheats',NY]],1],
 ['Audio',[['Game Sound',['On','Muted'],'sound'],['Menu Sounds',['On','Off'],'navsound']],2],
 ['Display',[['Look',['Crisp','Soft','Sharp'],'look'],['Edges',['Off','On'],'edges'],['Smooth Frames',['On','Off'],'smooth'],['Auto-Save',['Off','1 Min','3 Min','5 Min','10 Min'],'autosave'],['Picture Shape',['4:3'],'shape']],5]];
// LOAD inside the launcher (his word 2026-12-25: Load and the memory card must be pages here, not a jump into the game; only saving stays in the game).
// Read from the phone when the page opens: our saved states (start straight from one) and the saves on the card image (read only: the game loads those itself).
function dyn(){let J={states:[],card:[],copies:[]};try{J=JSON.parse(A.saves())}catch(e){}
  const L=J.states.map(s=>['Saved '+s.t,'start here','state:'+s.f]);J.card.forEach(c=>L.push([c.title||c.n,c.t+' \u00b7 on the card','title']));
  const n=L.length;if(!n)L.push(['No saves yet','save in the game first']);
  L.push(['Memory card',J.card.length?J.card.length+' saves \u00b7 '+J.card.reduce((a,c)=>a+c.kb,0)+' KB used':'empty']);L.push(['Card copies',J.copies.length?J.copies.length+' kept \u00b7 newest '+J.copies[0].t:'none yet']);
  T[1][1]=L;T[1][2]=Math.max(n,1)}
document.addEventListener('visibilitychange',()=>{if(!document.hidden&&page=='menu'){built=-1;paint()}});
const isSet=r=>Array.isArray(r[1]),val=r=>isSet(r)?r[1][Math.min(A.get(r[2]),r[1].length-1)]:typeof r[1]=='function'?r[1]():r[1];
let page='boot',tab=0,row=0,built=-1;
$('#tabs').innerHTML=T.map((x,i)=>'<div class="tab" data-i="'+i+'">'+x[0]+'</div>').join('');
// SMOOTH MENUS (his rule): rows are built once per tab; a move only changes the highlight and one value.
function paint(){const t=T[tab];$$('.tab').forEach((e,i)=>e.classList.toggle('on',i==tab));$('#big').textContent=t[0];const box=$('#rows');
  if(built!=tab){if(tab==1)dyn();box.innerHTML=t[1].map((r,i)=>'<div class="r'+(i>=t[2]?' dim':'')+'" data-i="'+i+'"><span>'+r[0]+'</span><em></em></div>').join('');built=tab}
  [...box.children].forEach((e,i)=>{e.classList.toggle('on',i==row);const v=val(t[1][i]),m=e.lastChild;if(m.textContent!=v)m.textContent=v})}
function move(d){const n=T[tab][2];if(n<2)return;if(row>=n)row=0;row=(row+d+n)%n;snd('move');paint()}
function side(d){tab=(tab+d+T.length)%T.length;row=0;snd('back');nextArt();paint()}
function ok(){const r=T[tab][1][row];if(isSet(r)){const n=r[1].length;if(n>1)A.set(r[2],(A.get(r[2])+1)%n);snd('move');paint();return}
  if(r[2]){snd('ok');setTimeout(()=>A.play(r[2]),350);return}snd('move')}
const V=!!(window.Android&&A.bootVideo&&A.bootVideo());let booted=false,bt=[],loop;
function clear(on){document.documentElement.style.background=document.body.style.background=S.style.background=$('#boot').style.background=on?'transparent':'';[...S.children].forEach(e=>{if(e.id!='boot')e.style.visibility=on?'hidden':''})}
function endBoot(){if(booted)return;booted=true;bt.forEach(clearTimeout);if(V){clear(false);A.bootEnd()}$('#boot').style.display='none';page='menu';paint();loop=setInterval(nextArt,7000)}
function boot(){if(V){clear(true);return}const I=$$('#boot img');I.forEach(i=>i.src=img(i.dataset.k));let t=300;I.forEach(im=>{bt.push(setTimeout(()=>{I.forEach(x=>x.style.opacity=0);im.style.opacity=1},t));t+=1400});bt.push(setTimeout(endBoot,t))}
function act(k){if(!booted){endBoot();return}if(k=='up')move(-1);if(k=='down')move(1);if(k=='left')side(-1);if(k=='right')side(1);if(k=='ok')ok();if(k=='back'&&tab){tab=0;row=0;snd('back');paint()}}
onkeydown=e=>{const m={ArrowUp:'up',ArrowDown:'down',ArrowLeft:'left',ArrowRight:'right',Enter:'ok',' ':'ok',Backspace:'back',Escape:'back'}[e.key];if(m){e.preventDefault();act(m)}};
S.onclick=e=>{if(!booted)return endBoot();const t=e.target.closest('.tab'),r=e.target.closest('.r');if(t){tab=+t.dataset.i;row=0;snd('back');nextArt();paint()}else if(r&&+r.dataset.i<T[tab][2]){if(+r.dataset.i==row)ok();else{row=+r.dataset.i;snd('move');paint()}}};
const Q=new URLSearchParams(location.search);
if(Q.get('p')){booted=true;$('#boot').style.display='none';tab=+Q.get('p').replace('tab','')||0;row=+Q.get('sel')||0;ai=tab%ART.length;art();page='menu';paint()}else boot();

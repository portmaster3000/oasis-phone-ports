
const A=window.Android||{frame:n=>'sly3-frames/frame_'+n+'.jpg',get:k=>0,set:(k,v)=>{},play:m=>{},info:w=>'(on the phone)',snd:n=>false,saves:()=>'{"states":[],"card":[],"copies":[]}'};
const img=k=>A.frame(k);
const $=q=>document.querySelector(q),$$=q=>[...document.querySelectorAll(q)],S=$('#s');
function fit(){const k=Math.min(innerWidth/2340,innerHeight/1080);S.style.transform='scale('+k+')'}fit();onresize=fit;
const BG=['bg1','bg2','bg3','bg4'].map(img);let bi=0,fl=0;$('#bgA').src=BG[0];$('#bgB').src=BG[1];
setInterval(()=>{bi=(bi+1)%4;const a=$('#bgA'),b=$('#bgB');if(fl){a.src=BG[bi];a.style.opacity=1;b.style.opacity=0}else{b.src=BG[bi];b.style.opacity=1;a.style.opacity=0}fl^=1},5500);
$('#logo').src=img('logo');$('#mf').src=img('menu');$('#sl').src=img('sideL');$('#sr').src=img('sideR');
// rain (our own design)
const C=$('#rain').getContext('2d'),R=[...Array(160)].map((_,i)=>({x:(i*211)%2500,y:(i*97)%1080,l:18+(i%5)*9,v:22+(i%7)*4}));
(function rain(){C.clearRect(0,0,2340,1080);C.strokeStyle='rgba(170,205,255,.22)';C.lineWidth=2;C.beginPath();for(const r of R){r.y+=r.v;r.x-=r.v*.22;if(r.y>1090){r.y=-30;r.x=(r.x+977)%2500}C.moveTo(r.x,r.y);C.lineTo(r.x-r.l*.22,r.y+r.l)}C.stroke();requestAnimationFrame(rain)})();
// SOUNDS: the game's own when the files are in the app's folder (move/ok/back.wav); a made tone only while a file is missing.
let AC;function tone(f,d,v,ty){try{AC=AC||new AudioContext();const o=AC.createOscillator(),g=AC.createGain();o.type=ty||'triangle';o.frequency.setValueAtTime(f,AC.currentTime);g.gain.setValueAtTime(v||.05,AC.currentTime);g.gain.exponentialRampToValueAtTime(.0001,AC.currentTime+d);o.connect(g).connect(AC.destination);o.start();o.stop(AC.currentTime+d)}catch(e){}}
const snd=n=>{if(A.get('navsound')==1)return;if(!(A.snd&&A.snd(n)))tone(n=='ok'?660:n=='back'?260:520,n=='move'?.07:.15,.05,n=='move'?'square':'triangle')};
// A row: [label, band text, action] (action 'continue' | 'title' starts the game) or [label, text, [choices], Settings.kt key].
const NY='Not built yet.';
const M=[['Continue','','continue'],['New Game...','Opens the game\'s own title. Your saves are not touched.','title'],['Load Game...','','load'],
 ['Scene Select...','Start at any episode or job. '+NY],['Cheats...','Off unless you turn them on. '+NY],
 ['Look','How the picture is enlarged.',['Crisp','Soft','Sharp'],'look'],['Edges','Smooths jagged edges.',['Off','On'],'edges'],['Frame Smoothing','Every picture on an even beat.',['On','Off'],'smooth'],
 ['Game Sound','Muted starts the game silent.',['On','Muted'],'sound'],['Menu Sounds','This screen\'s own sounds.',['On','Off'],'navsound'],['Auto-Save','A save of the exact moment.',['Off','1 Min','3 Min','5 Min','10 Min'],'autosave'],
 ['About...','']];
// LOAD inside the launcher (his word 2026-12-25: Load and the memory card must be pages here, not a jump into the game; only saving stays in the game).
// Read from the phone when the page opens: our saved states (start straight from one) and the saves on the card image (read only: the game loads those itself).
let LD=[];function dyn(){let J={states:[],card:[],copies:[]};try{J=JSON.parse(A.saves())}catch(e){}
  LD=J.states.map(s=>['Saved '+s.t,'Starts right where this was saved.','state:'+s.f]);J.card.forEach(c=>LD.push([c.title||c.n,'On the memory card, saved '+c.t+'. The game loads this one itself: it opens at its title.','title']));
  if(!LD.length)LD.push(['No saves yet','Save in the game first: saving stays in the game.']);LD=LD.slice(0,6)}
let li=0;
const isSet=m=>Array.isArray(m[2]),val=m=>m[2][Math.min(A.get(m[3]),m[2].length-1)],lab=m=>isSet(m)?m[0]+': '+val(m):m[0];
let page='boot',sel=0,band=0;
function bandText(m){if(m[2]=='continue')return 'Newest auto-save: '+A.info('quick')+' &nbsp;&middot;&nbsp; press again to play';
  if(m[2]=='load')return (LD.length>1?'&#9664; ':'')+'<b style="color:#ffd21a">'+LD[li][0]+'</b>'+(LD.length>1?' &#9654; &nbsp; '+(li+1)+' of '+LD.length:'')+' &nbsp;&middot;&nbsp; '+LD[li][1]+(LD[li][2]?' &nbsp;&middot;&nbsp; press again to play':'');
  if(m[2]=='title')return m[1]+' &nbsp;&middot;&nbsp; press again to play';
  if(isSet(m))return m[2].map((c,i)=>i==Math.min(A.get(m[3]),m[2].length-1)?'<b style="color:#ffd21a">'+c+'</b>':c).join(' &nbsp; ');
  if(m[0]=='About...')return 'Build '+A.info('version')+' &nbsp;&middot;&nbsp; Disc: '+A.info('disc')+' &nbsp;&middot;&nbsp; Card: '+A.info('card');return m[1]}
function paint(){S.className=(page=='menu'?'m ':'')+(band?'b':'');
  const h=[-2,-1,0,1,2].map(d=>'<div class="it'+(d==0?' on':Math.abs(d)==1?' near':'')+'">'+lab(M[(sel+d+M.length)%M.length])+'</div>').join('');if($('#roll').innerHTML!=h)$('#roll').innerHTML=h;$('#roll').style.top='-16px';
  $('#save').innerHTML='Memory card: '+A.info('card')+'<small>Card copies: '+A.info('copies')+'</small>';
  $('#bh').innerHTML=lab(M[sel]).replace('...','');$('#bv').innerHTML=bandText(M[sel])}
function change(d){const m=M[sel];if(m[2]=='load'){li=(li+d+LD.length)%LD.length;snd('move');paint();return}if(!isSet(m))return;const n=m[2].length;A.set(m[3],(A.get(m[3])+d+n)%n);snd('move');paint()}
function move(d){if(page!='menu')return;if(band)return;sel=(sel+d+M.length)%M.length;snd('move');paint()}   // the game's list wraps (its menu, run e)
function ok(){if(page=='title'){page='menu';snd('ok');paint();return}const m=M[sel];
  if(!band){if(m[2]=='load'){dyn();li=0}band=1;snd('ok');paint();return}
  if(m[2]=='load'){const a=LD[li][2];if(a){snd('ok');setTimeout(()=>A.play(a),350);band=0;setTimeout(paint,600)}else snd('move');return}
  if(isSet(m))return change(1);if(m[2]=='continue'||m[2]=='title'){snd('ok');setTimeout(()=>A.play(m[2]),350);band=0;setTimeout(paint,600);return}snd('move')}
function back(){if(band){band=0;snd('back')}else if(page=='menu'){page='title';snd('back')}paint()}
const V=!!(window.Android&&A.bootVideo&&A.bootVideo());let booted=false,bt=[];
function clear(on){document.documentElement.style.background=document.body.style.background=S.style.background=$('#boot').style.background=on?'transparent':'';[...S.children].forEach(e=>{if(e.id!='boot')e.style.visibility=on?'hidden':''})}
function endBoot(){if(booted)return;booted=true;bt.forEach(clearTimeout);if(V){clear(false);A.bootEnd()}$('#boot').style.display='none';page='title';paint()}
function boot(){if(V){clear(true);return}const I=$$('#boot img');I.forEach(i=>i.src=img(i.dataset.k));let t=300;I.forEach(im=>{bt.push(setTimeout(()=>{I.forEach(x=>x.style.opacity=0);im.style.opacity=1},t));t+=1500});bt.push(setTimeout(endBoot,t))}
function act(k){if(!booted){endBoot();return}if(k=='up')move(-1);if(k=='down')move(1);if(k=='left'&&band)change(-1);if(k=='right'&&band)change(1);if(k=='ok')ok();if(k=='back')back()}
onkeydown=e=>{const m={ArrowUp:'up',ArrowDown:'down',ArrowLeft:'left',ArrowRight:'right',Enter:'ok',' ':'ok',Backspace:'back',Escape:'back'}[e.key];if(m){e.preventDefault();act(m)}};
S.onclick=e=>{if(!booted)return endBoot();if(page=='title')return ok();const r=S.getBoundingClientRect(),y=(e.clientY-r.top)/(r.height/1080);if(band){if(y>760)ok();else back()}else if(y<560)move(-1);else if(y>650&&y<760)move(1);else if(y<=650)ok();else back()};
const Q=new URLSearchParams(location.search);if(Q.get('p')){booted=true;document.querySelectorAll('*').forEach(e=>{e.style.transitionDuration='0s';e.style.transitionDelay='0s'});$('#boot').style.display='none';page=Q.get('p')=='title'?'title':'menu';band=Q.get('p')=='band'?1:0;sel=+Q.get('sel')||0;paint()}else boot();

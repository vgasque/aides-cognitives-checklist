/* Sonde jetable du clavier — relève les deux viewports à chaque changement, pour comparer les valeurs
   d'`interactive-widget`. Rien n'est écrit sur l'appareil ; le relevé ne part que par « Copier ». */
(function(){
  'use strict';
  var vv=window.visualViewport, t0=Date.now(), log=[], last='';
  var $=function(id){return document.getElementById(id);};
  var r1=function(n){return Math.round(n*10)/10;};
  function snap(ev){
    var d=$('dock').getBoundingClientRect(), h=$('hd').getBoundingClientRect(), a=document.activeElement;
    return {t:Date.now()-t0, ev:ev, foc:a&&a.id||'', ih:innerHeight, vvh:vv?r1(vv.height):null, vvt:vv?r1(vv.offsetTop):null,
      vvpt:vv?r1(vv.pageTop):null, sc:vv?r1(vv.scale):null, sy:r1(scrollY), vh:$('u-vh').offsetHeight, dvh:$('u-dvh').offsetHeight,
      svh:$('u-svh').offsetHeight, lvh:$('u-lvh').offsetHeight, dockTop:r1(d.top), dockBot:r1(d.bottom), hdTop:r1(h.top),
      docH:document.documentElement.scrollHeight};
  }
  function env(){
    var sa=!!(navigator.standalone||matchMedia('(display-mode: standalone)').matches);
    var m=document.querySelector('meta[name=viewport]').content;
    return {mode:document.body.dataset.mode, meta:m, standalone:sa, ua:navigator.userAgent, screenH:screen.height, screenW:screen.width,
      dpr:devicePixelRatio, vk:'virtualKeyboard' in navigator};
  }
  function paint(s){
    var e=env();
    $('live').textContent='standalone '+e.standalone+' · écran '+e.screenW+'×'+e.screenH+'\n'+
      'innerHeight '+s.ih+' · visualViewport '+s.vvh+' (décalage '+s.vvt+', zoom '+s.sc+')\n'+
      '100vh '+s.vh+' · 100dvh '+s.dvh+' · 100svh '+s.svh+' · 100lvh '+s.lvh+'\n'+
      'barre du bas : haut '+s.dockTop+', bas '+s.dockBot+'  ·  en-tête collant : haut '+s.hdTop+'\n'+
      'défilement '+s.sy+' · champ actif '+(s.foc||'aucun')+' · relevés '+log.length;
  }
  function rec(ev){
    var s=snap(ev), k=[s.ih,s.vvh,s.vvt,s.dvh,s.dockTop,s.hdTop,s.foc].join('|');
    if(k!==last||ev==='focusout+600'||ev==='focusout+1500'){last=k;log.push(s);if(log.length>400)log.shift();}
    paint(s);
  }
  if(vv){vv.addEventListener('resize',function(){rec('vv.resize');});vv.addEventListener('scroll',function(){rec('vv.scroll');});}
  addEventListener('resize',function(){rec('win.resize');});
  addEventListener('scroll',function(){rec('scroll');},{passive:true});
  document.addEventListener('focusin',function(e){rec('focusin');[300,900].forEach(function(ms){setTimeout(function(){rec('focusin+'+ms);},ms);});});
  document.addEventListener('focusout',function(){rec('focusout');setTimeout(function(){rec('focusout+600');},600);setTimeout(function(){rec('focusout+1500');},1500);});
  $('cp').addEventListener('click',function(){
    var txt=JSON.stringify({env:env(),log:log});$('out').value=txt;
    if(navigator.clipboard&&navigator.clipboard.writeText){navigator.clipboard.writeText(txt).then(function(){$('cp').textContent='Copié ✓';},function(){$('out').select();});}
    else $('out').select();
  });
  $('rz').addEventListener('click',function(){log=[];last='';$('out').value='';rec('reset');});
  rec('load');
})();

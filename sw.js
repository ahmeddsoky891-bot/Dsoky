/* DSOKY service worker — offline app shell + استقبال ملفات «مشاركة» أندرويد */
var CACHE = 'dsoky-v432w50';  /* v432·w50: PEGCAD بقى يظهر في قائمة «مشاركة» أندرويد (Web Share Target) — أي ملف من واتساب أو أي تطبيق بيتفتح على طول · v431·w49: الشريط العلوي بقى بيحترم safe-area (النوتش/شريط الحالة) + بيلتف بدل ما الزراير تتقص، والرسمة بتتحرك تحته أوتوماتيك · v430·w48: القمر الصناعي بيظبط العرض على الرسمة نفسها (نسب مئوية) مش على أقصى الحدود، وبيقول لو فيه عناصر بعيدة · v429·w47: «اقترح إزاحة» بقى اقتراح بس (90%+ وإلا مفيش حاجة)، مفيش أي تطبيق تلقائي، ومسح أي إزاحة محفوظة قديمة · v428·w46: تصحيح إهليلج مصر الأحمر (Helmert 1906 الصح) + تحويل datum الرسمي لـ WGS84 · v427·w45: «ظبط تلقائي» للقمر الصناعي · v426·w44: شريط الألوان السريع اتشال من شاشة الرسم — الألوان جوه تاب «اللون» بس · v425·w43: القمر الصناعي: «إزاحة الرسمة» بالمتر + «ظبط على نقطة» (نقطتين) + تصليح إشارة اللمسة على الخريطة وتصليح «معايرة» · v424·w42: اللون بيتطبق على طول من غير «✔ تأكيد النقطة» · v423: تحديد المقاس ومسحه و«مسح الكل» */
var SHELL = ['./', './index.html', './download.html', './version.js', './icon.png', './manifest.json'];

/* كاش منفصل لملف المشاركة — بيتفضّى بعد ما الصفحة تاخده، ومش بيتأثر بتحديث نسخة */
var SHARE_CACHE = 'dsoky-shared';
var SHARE_KEY = './__shared-file';

self.addEventListener('install', function(e){
  self.skipWaiting();
  e.waitUntil(caches.open(CACHE).then(function(c){
    return Promise.all(SHELL.map(function(u){
      return c.add(new Request(u, {cache:'reload'})).catch(function(){});
    }));
  }));
});

self.addEventListener('activate', function(e){
  e.waitUntil(
    caches.keys().then(function(ks){
      return Promise.all(ks.map(function(k){ return (k===CACHE || k===SHARE_CACHE) ? null : caches.delete(k); }));
    }).then(function(){ return self.clients.claim(); })
  );
});

/* ===== استقبال «مشاركة» من تطبيق تاني (Web Share Target Level 2) =====
   أندرويد بيعمل POST multipart على /share-target وفيه الملف في الحقل «file».
   بنخزنه في كاش، وبعدين بنعمل 303 ريدايركت على الصفحة نفسها وهي اللي بتاخده. */
function shareGoBack(code){
  var base;
  try{ base = (self.registration && self.registration.scope) || self.location.href; }
  catch(_){ base = self.location.href; }
  return Response.redirect(base + '?share-target=' + code, 303);
}

function handleShare(req){
  return Promise.resolve().then(function(){
    return req.formData();
  }).then(function(fd){
    var f = null;
    try{ f = fd.get('file'); }catch(_){ f = null; }
    if(!f || typeof f === 'string' || typeof f.size !== 'number') return shareGoBack('empty');
    var name = f.name || 'shared-file';
    var type = f.type || 'application/octet-stream';
    return caches.open(SHARE_CACHE).then(function(c){
      return c.keys().then(function(ks){
        return Promise.all(ks.map(function(k){ return c.delete(k); }));
      }).then(function(){
        var res = new Response(f, {headers:{
          'Content-Type': type,
          'X-Share-Name': encodeURIComponent(name),
          'X-Share-Type': type
        }});
        return c.put(new Request(new URL(SHARE_KEY, self.location.href).href), res);
      }).then(function(){ return shareGoBack('1'); });
    });
  }).catch(function(){ return shareGoBack('err'); });
}

self.addEventListener('fetch', function(e){
  var req = e.request;
  var url;
  try{ url = new URL(req.url); }catch(_){ return; }
  if(url.origin !== self.location.origin) return;

  /* مشاركة ملف من تطبيق تاني: بتيجي POST — لازم تتعالج قبل شرط الـ GET اللي تحت */
  if(req.method === 'POST' && /\/share-target\/?$/.test(url.pathname)){
    e.respondWith(handleShare(req));
    return;
  }
  if(req.method !== 'GET') return;

  var isDoc = req.mode === 'navigate' || (req.headers.get('accept')||'').indexOf('text/html') >= 0;
  if(isDoc){
    e.respondWith(
      fetch(req).then(function(r){
        var cp = r.clone();
        caches.open(CACHE).then(function(c){ c.put(req, cp); }).catch(function(){});
        return r;
      }).catch(function(){
        return caches.match(req).then(function(m){ return m || caches.match('./index.html'); })
          .then(function(m){ return m || new Response('<h1>offline</h1>', {status:503, headers:{'Content-Type':'text/html'}}); });
      })
    );
    return;
  }

  e.respondWith(
    caches.match(req).then(function(m){
      if(m) return m;
      return fetch(req).then(function(r){
        if(r && r.status === 200 && r.type === 'basic'){
          var cp = r.clone();
          caches.open(CACHE).then(function(c){ c.put(req, cp); }).catch(function(){});
        }
        return r;
      }).catch(function(){ return new Response('', {status:504}); });
    })
  );
});

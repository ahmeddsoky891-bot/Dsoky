/* DSOKY service worker — offline app shell */
var CACHE = 'dsoky-v419w37';  /* v419·w37: شرايط أسماء الرسومات المفتوحة فوق الرسمة اتشالت (والنافذة الصغيرة بتاعة الرسمة التانية كمان) — التبديل بين الرسومات المفتوحة بقى جوه «رسوماتي» · v418: satellite pinch smooth, measure point saved on hold with no confirmation, saved-points list */
var SHELL = ['./', './index.html', './download.html', './version.js', './icon.png', './manifest.json'];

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
      return Promise.all(ks.map(function(k){ return k===CACHE ? null : caches.delete(k); }));
    }).then(function(){ return self.clients.claim(); })
  );
});

self.addEventListener('fetch', function(e){
  var req = e.request;
  if(req.method !== 'GET') return;
  var url;
  try{ url = new URL(req.url); }catch(_){ return; }
  if(url.origin !== self.location.origin) return;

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

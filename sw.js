/* DSOKY service worker — offline app shell · w314 (v694)
   ---------------------------------------------------------------------------
   القاعدة الجديدة: التطبيق يفتح من غير نت على طول، ومستحيل تطلع شاشة بيضا.
   · التثبيت (install) بقى خفيف جدًا: بيحفظ صفحة «مفيش إنترنت» بس — عشان آيفون
     مابيوقفش التثبيت لو الملفات الكبيرة اتأخرت.
   · النسخة الكبيرة (index.html) بتتحفظ في الخلفية بعد التنشيط (warm) وكمان مع
     أي فتح والتطبيق متصل بالنت.
   · أي تنقّل (فتح التطبيق) بيجيب من النت لو النت شغال، ولو مفيش نت أو النت
     بطيء أكتر من ١.٥ ثانية بياخد النسخة المحفوظة فورًا — من غير أي انتظار.
   · الردود المحفوظة بتتخزن من غير Content-Encoding / Content-Length / Vary
     (دي اللي كانت بتخلي سفاري يطلع صفحة بيضا من الكاش).
   · مفيش أي رد ممكن يفشل: أي خطأ بيرجع صفحة «مفيش إنترنت» مش صفحة فاضية.
   · الكاش القديم مابيتمسحش غير بعد ما النسخة الجديدة تكون اتحفظت.
   · w138: الصفحة مابتحاولش تحمّل sw.js والنت مقطوع، ومابتسجّلش الوركر تاني لو مسجل،
     وأي خطأ من الوركر مابيوصلش للشاشة كبانر أحمر.
   · w139: manual.html (كتيب التطبيق) بقى بيتحفظ مع الهيكل، فبيفتح أوفلاين بعد أول فتح أونلاين.
   · w140 (v520): كاش جديد عشان جدول تصحيح الترافرس ونسبة الإغلاق وتغيير اسم التطبيق.
   · w141 (v521): كاش جديد مع نسخة المساعد الجديدة (وضع المطوّر المخفي وعتبة الثقة).
   · w155 (v535): كاش جديد مع إصلاح لوحة الليسب (رسائل واضحة بدل السكوت).
   · w156 (v536): كاش جديد مع أدوات المساحة (تقسيم قطعة أرض، منحنى أفقي، تقاطع، توقيع من محطة، حساب عكسي ومباشر).
   · w157 (v537): subst بيقارن بالقيمة، entmakex بيرجّع العنصر، getdist/getangle من الرسمة، وإزاحة العلامة بقت تفرّق بين اللمس والماوس.
   · w158 (v538): كل اللوحات والصفحات بتحترم النوتش وشريط الحالة ومؤشر الهوم.
   · w159 (v539): رقم النسخة في صفحات الكتيب/about/privacy/download بقى بيتقرا من VER هنا فمابيقِدمش.
   · w160 (v540): وضع Lite + التقاط تلقائي (نهاية/منتصف/مركز/تقاطع/عمودي).
   · w169 (v549): مسار الرسم اتقسم دفعات (الزووم بقى سريع على الرسمات الكبيرة) +
     نور الأداة رجع يفضل شغال في التطبيق الكامل، و«الرئيسية» فوق في Lite مكان ✕.
   · w169b: كاش LIBS ثابت لمكتبة الـDWG (libredwg + الـwasm ١٠ ميجا) و kb.json —
     مابيتشالش مع التحديث، والـwasm بقى يدخل الكاش (الحد اتوسّع من ٦ لـ٢٠ ميجا).
   · w170 (v550): العناصر اللي ليها سماكة/نوع خط بتتقصّ زي غيرها (الزووم بقى أسرع في
     الرسمات الحقيقية)، وأداة الزاوية من غير سناب وبخط مطاطي و+ على كل نقطة.
   · w171 (v551): رسالة ترحيب مرة واحدة أول التثبيت، والتطبيق بيفتح على آخر شاشة
     كان عليها (مش بيجبر Lite مع كل تحديث).
   · w172 (v552): جدول اختصارات أوتوكاد (١٠٥) مربوط كله بأدوات وأفعال موجودة فعلًا.
   ---------------------------------------------------------------------------    · w314 (v694): بولي لاين بقوس حقيقي (bulge) + سبلاين محسوب صح (de Boor) + دايرة تحت مقياس غير متساوي بتتحول قطع ناقص + عكس اتجاه القوس + هاتش بفتحات (even-odd) + تهشير متعدد الحلقات.
*/
var TAG = 'w314';
var VER = 630;   /* رقم نسخة الويب — الصفحات التانية بتقراه من هنا */
var SHELL = 'dsoky-shell-' + TAG;   /* الهيكل: صفحة التطبيق + الملفات الصغيرة */
var RT    = 'dsoky-rt-' + TAG;      /* أي حاجة تانية بتتحمّل وقت الاستخدام */
var SHELL_KEY = './__shell.html';   /* مفتاح ثابت لصفحة التطبيق */
var OFF_KEY   = './__offline.html'; /* صفحة «مفيش إنترنت» */
var LIBS = 'dsoky-libs-v1';   /* مكتبة الـDWG والمساعد: كاش ثابت مابيتمسحش مع التحديث */
var MAX_BYTES = 20 * 1024 * 1024;    /* مش بنحفظ ملف أكبر من كده — الـwasm بتاع الـDWG ١٠ ميجا */

var OFFLINE_HTML =
  '<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8">' +
  '<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">' +
  '<title>Dsoky Surveyor</title><style>' +
  'html,body{margin:0;height:100%;background:#0b0f13;color:#e8eef5;font-family:system-ui,Tahoma,sans-serif}' +
  '.w{min-height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:12px;padding:28px;text-align:center;box-sizing:border-box}' +
  '.b{font-weight:800;font-size:27px;letter-spacing:.5px;color:#3fa9f5}' +
  '.u{font-size:12.5px;color:#7f8fa0;letter-spacing:2px;margin-top:-6px}' +
  '.s{font-size:15px;line-height:1.9;color:#9fb0c2;max-width:430px;margin-top:10px}' +
  '.n{font-size:12.5px;color:#5f7183;max-width:430px;line-height:1.7}' +
  'button{margin-top:14px;background:#1f6feb;color:#fff;border:0;border-radius:12px;padding:13px 26px;' +
  'font:700 15px system-ui,Tahoma,sans-serif}' +
  '</style></head><body><div class="w">' +
  '<div class="b">Dsoky Surveyor</div><div class="u">DSOKY</div>' +
  '<div class="s">مفيش إنترنت دلوقتي، والتطبيق لسه ماحمّلش نسخة تشتغل من غيره.</div>' +
  '<div class="n">افتح التطبيق مرة واحدة والنت شغال (ثانية واحدة كفاية)، وبعد كده هيفتح عادي من غير نت.</div>' +
  '<button onclick="location.reload()">جرّب تاني</button>' +
  '</div></body></html>';

/* ---------------- helpers ---------------- */
function abs(u){ try{ return new URL(u, self.location.href).href; }catch(e){ return u; } }

function offlineResponse(){
  return new Response(OFFLINE_HTML, {status:200, headers:{'Content-Type':'text/html; charset=utf-8'}});
}

/* بنشيل الهيدرز اللي بتخلي سفاري يطلع صفحة بيضا لما الرد ييجي من الكاش */
function clean(resp){
  var h = new Headers();
  ['content-type','content-language'].forEach(function(k){
    var v = null;
    try{ v = resp.headers.get(k); }catch(e){}
    if(v) h.set(k, v);
  });
  if(!h.get('content-type')) h.set('Content-Type','text/html; charset=utf-8');
  return resp.blob().then(function(b){
    if(b.size > MAX_BYTES) return null;
    return new Response(b, {status: resp.status || 200, statusText: resp.statusText || 'OK', headers: h});
  });
}

function put(cacheName, key, resp){
  return clean(resp).then(function(r){
    if(!r) return false;
    return caches.open(cacheName).then(function(c){ return c.put(abs(key), r); }).then(function(){ return true; });
  }).catch(function(){ return false; });
}

function ok(resp){
  return !!resp && (resp.status === 200 || resp.status === 0) && resp.status !== 206;
}

function readDoc(){
  return caches.match(abs(SHELL_KEY), {cacheName: SHELL}).catch(function(){ return null; })
    .then(function(m){ return m || caches.match(abs('./index.html'), {cacheName: SHELL}); })
    .then(function(m){ return m || caches.match(abs('./'), {cacheName: SHELL}); })
    .then(function(m){ return m || null; })
    .catch(function(){ return null; });
}

/* تحميل هيكل التطبيق وحفظه — بيتنادى بعد التنشيط ومع أي رسالة DSOKY_WARM */
/* نسخة التطبيق بتتحفظ تحت مفتاحين: المفتاح الثابت و /index.html — عشان أي فتح يلاقيها */
function storeDoc(resp){
  var a = null, b = null;
  try{ a = resp.clone(); }catch(_){}
  try{ b = resp.clone(); }catch(_){}
  return Promise.all([
    a ? put(SHELL, SHELL_KEY, a) : null,
    b ? put(SHELL, './index.html', b) : null
  ]).then(function(){ return true; }).catch(function(){ return false; });
}

function warm(){
  var list = ['./index.html', './manual.html', './manifest.json', './icon-192.png', './icon-512.png', './icon.png', './download.html'];
  var chain = Promise.resolve();
  list.forEach(function(u){
    chain = chain.then(function(){
      return fetch(new Request(abs(u), {cache:'no-cache', credentials:'same-origin'}))
        .then(function(r){
          if(!ok(r)) return null;
          if(u === './index.html') return storeDoc(r);
          return put(SHELL, u, r.clone());
        })
        .catch(function(){});
    });
  });
  return chain.then(function(){ return true; }).catch(function(){ return false; });
}

/* ملفات المكتبة والمساعد بتتحفظ في كاش ثابت لوحدها — التحديث مابيمسحهاش،
   فمكتبة الـDWG مش بتتحمّل من الأول مع كل نسخة جديدة */
function extras(){
  return Promise.all(['./libredwg.js','./libredwg-wasm.js','./kb.json'].map(function(u){
    return caches.match(abs(u),{cacheName:LIBS}).then(function(m){
      if(m) return;
      return fetch(abs(u),{cache:'no-cache'}).then(function(r){ if(ok(r)) return put(LIBS,u,r); });
    }).catch(function(){});
  }));
}

/* ننقل نسخة التطبيق من كاش قديم لو الكاش الجديد لسه فاضي (وقت التحديث) */
function migrate(){
  return readDoc().then(function(have){
    if(have) return true;
    return caches.keys().then(function(keys){
      var olds = keys.filter(function(k){ return k !== SHELL && k !== RT && k.indexOf('dsoky') === 0; });
      var chain = Promise.resolve(false);
      olds.forEach(function(k){
        chain = chain.then(function(done){
          if(done) return true;
          return caches.open(k).then(function(c){
            return c.match(abs('./index.html')).then(function(m){ return m || c.match(abs('./')); })
              .then(function(m){ return m || c.match(abs(SHELL_KEY)); });
          }).then(function(m){
            if(!m) return false;
            return put(SHELL, SHELL_KEY, m);
          }).catch(function(){ return false; });
        });
      });
      return chain;
    });
  }).catch(function(){ return false; });
}

/* الكاش القديم بيتشال بس لما النسخة الجديدة تكون موجودة فعلًا */
function purgeOld(){
  return readDoc().then(function(have){
    if(!have) return false;
    return caches.keys().then(function(keys){
      return Promise.all(keys.map(function(k){
        if(k === SHELL || k === RT || k === LIBS) return null;
        return caches.delete(k).catch(function(){});
      }));
    }).then(function(){ return true; });
  }).catch(function(){ return false; });
}

/* ---------------- lifecycle ---------------- */
self.addEventListener('install', function(e){
  /* تثبيت خفيف جدًا: صفحة «مفيش إنترنت» بس — عشان مايفشلش على آيفون */
  self.skipWaiting();
  e.waitUntil(
    put(SHELL, OFF_KEY, offlineResponse()).catch(function(){})
  );
});

self.addEventListener('activate', function(e){
  e.waitUntil(
    Promise.resolve()
      .then(function(){ try{ return self.clients.claim(); }catch(_){ return null; } })
      .then(function(){ return migrate(); })
      .then(function(){ return purgeOld(); })
      /* warm و extras من غير انتظار: لو استنينا التحميل هنا، التنشيط بيتأخر
         وسفاري بيلغي الوركر — والصفحة بتطلب DSOKY_WARM بنفسها بعد الفتح */
      .then(function(){ warm(); extras(); })
      .catch(function(){})
  );
});

/* ---------------- fetch ---------------- */
self.addEventListener('fetch', function(e){
  var req = e.request;
  if(!req || req.method !== 'GET') return;
  var url;
  try{ url = new URL(req.url); }catch(_){ return; }
  if(url.origin !== self.location.origin) return;

  var path = url.pathname;
  var isDoc = (req.mode === 'navigate') || ((req.headers.get('accept') || '').indexOf('text/html') >= 0);
  var alwaysFresh = /(?:^|\/)(?:sw\.js|version\.js)$/.test(path);

  if(alwaysFresh){
    /* sw.js و version.js لازم ييجوا من النت دايمًا (فحص التحديث) */
    e.respondWith(
      fetch(req).catch(function(){ return caches.match(req); })
        .then(function(r){ return r || new Response('', {status:504, statusText:'offline'}); })
        .catch(function(){ return new Response('', {status:504, statusText:'offline'}); })
    );
    return;
  }

  if(isDoc){ e.respondWith(handleNav(req, url)); return; }

  e.respondWith(handleAsset(req));
});

function handleNav(req, url){
  var isAppDoc = /\/Dsoky\/?$/.test(url.pathname) || /\/index\.html$/.test(url.pathname);
  var docP = isAppDoc ? readDoc() : caches.match(req).then(function(m){ return m || readDoc(); }).catch(function(){ return readDoc(); });
  var offline = false;
  try{ offline = (self.navigator && self.navigator.onLine === false); }catch(_){}

  if(offline){
    return docP.then(function(m){ return m || offlineResponse(); }).catch(function(){ return offlineResponse(); });
  }

  /* v550: الفتحة الأولى كانت بتستنى النت ١.٥ ثانية (وأكتر على الشبكة الضعيفة) قبل ما تعرض
     النسخة المحفوظة، فالشاشة تفضل فاضية. دلوقتي النسخة المحفوظة بتتعرض على طول،
     والنت بيحدّثها في الخلفية للفتحة اللي بعدها. */
  if(isAppDoc){
    return docP.then(function(m){
      if(m){
        fetch(req).then(function(r){
          if(ok(r)){ var cp=null; try{ cp=r.clone(); }catch(_c){}
            if(cp) storeDoc(cp).catch(function(){}); }
        }).catch(function(){});
        return m;
      }
      return fetch(req).then(function(r){
        if(ok(r)){ var c2=null; try{ c2=r.clone(); }catch(_c2){} if(c2) storeDoc(c2).catch(function(){}); }
        return r;
      }).catch(function(){ return offlineResponse(); });
    }).catch(function(){ return offlineResponse(); });
  }

  var netP = fetch(req).then(function(r){
    if(ok(r)){
      var copy = null;
      try{ copy = r.clone(); }catch(_){}
      if(copy){
        if(isAppDoc) storeDoc(copy).catch(function(){});
        else put(SHELL, req.url, copy).catch(function(){});
      }
    }
    return r;
  }).catch(function(){ return null; });

  /* لو النت ماردّش في ١.٥ ثانية، بنعرض المحفوظ فورًا */
  var slow = new Promise(function(res){ setTimeout(function(){ res(null); }, 1500); });

  return Promise.race([netP, slow]).then(function(r){
    if(r) return r;
    return docP.then(function(m){ return m || netP; }).then(function(x){ return x || offlineResponse(); });
  }).catch(function(){
    return docP.then(function(m){ return m || offlineResponse(); }).catch(function(){ return offlineResponse(); });
  });
}

function handleAsset(req){
  return caches.match(req).then(function(m){
    if(m) return m;
    return fetch(req).then(function(r){
      if(r && r.status === 200 && r.type === 'basic'){
        var copy = null;
        try{ copy = r.clone(); }catch(_){}
        if(copy) put(RT, req.url, copy).catch(function(){});
      }
      return r;
    }).catch(function(){ return new Response('', {status:504, statusText:'offline'}); });
  }).catch(function(){ return new Response('', {status:504, statusText:'offline'}); });
}

/* ---------------- messages from the page ---------------- */
self.addEventListener('message', function(e){
  var d = e.data || {};
  if(d.type === 'DSOKY_WHO'){
    try{ if(e.source && e.source.postMessage) e.source.postMessage({type:'DSOKY_SW', cache: SHELL, tag: TAG}); }catch(_){}
    return;
  }
  if(d.type === 'DSOKY_WARM'){
    var p = readDoc().then(function(m){ return m || warm(); }).catch(function(){ return warm(); });
    try{ if(e.waitUntil) e.waitUntil(p.then(function(){ return extras(); })); }catch(_){}
    return;
  }
});

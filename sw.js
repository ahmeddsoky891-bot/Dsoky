/* DSOKY service worker — offline app shell */
var CACHE = 'dsoky-v443w61';  /* v443·w61: النقط بتتوزع على طبقات حسب عمود الوصف (العمود الخامس) — كل طبقة بعين إظهار/إخفاء ولون، والطبقة المخفية نقطها وأسماؤها تختفي ومش بتتلمس · v442·w60: زوم أعمق بكتير (لحد سنتيمترات) + النقط بقت علامة صغيرة بحجم ثابت والأسماء تظهر لما تقرب والنقط تتزاحم + «زوم على المحدد» في شريط التحديد + صف النقطة اللي خانات E/N فيه فاضية مابقاش يخرب الفيت · v441·w59: زرار «مسح» بيمسح الخط اللي دوس عليه بس (مش كل اللي مرسوم) + ملف النقط بيتعرض على الرسمة على طول من «أضف رسمة» من غير زرار «نقاط» · v440·w58: النقط المستوردة بقت قابلة للتحديد (لمسة أو مستطيل) + زرار «خط» بيرسم خط واحد واصل على النقط المحددة بترتيب أرقامها · v439·w57: أوبشن «تعديل الجدول» (مسح أي نقطة أو مسح الجدول كله) + «تحديد» في شريط الاختصارات بيظهر جوّه تاب اوتوكاد بس · v438·w56: اختيار نقط الجدول بقى زي قياس المسافة (علامة + فوق الصباع ٤٨ بكسل والسناب على مركز القايم) + أيقونة حفظ الزاوية بتظهر جوّه أداة قياس الزاوية بس · v437·w55: أداة قياس الزاوية بالتصميم الجديد (رأس/ضلعين/قوس/قيمة كبيرة + شريط Angle تحت + «حفظ الزاوية» مرسومة على الرسمة وتتشال بأداة «مسح») · v436·w54: علامة ⓘ جانب كل أداة في القوائم (Civil 3D/التخصصات/المزيد/أدوات) بتفتح وصف الأداة وخطواتها من بيانات التطبيق + ⓘ في هيدر بانل الأداة نفسها · v435·w53: زرار «فحص» في الشريط العلوي — تقرير جودة الرسم (خطوط مكررة/نقط مكررة/قطع بطول صفر) قراءة فقط + تصدير CSV · v434·w52: تحويل Egypt 1907 بقى Molodensky-Badekas (coordinate-frame) حول نقطة ارتكاز زي تعريف Egypt 1907 to WGS 84 (4) — الرسمة اتحركت ~162 م شرق و28 م جنوب لمكانها الصح · v433·w51: اتشالت خانة «بروفايل احترافي وأكتر من رسمة» من صفحة المميزات كلها · v432·w50: اتشال بند «بروفايل احترافي» من صفحة مميزات التطبيقات · v431·w49: الشريط العلوي بقى بيحترم safe-area (النوتش/شريط الحالة) + بيلتف بدل ما الزراير تتقص، والرسمة بتتحرك تحته أوتوماتيك · v430·w48: القمر الصناعي بيظبط العرض على الرسمة نفسها (نسب مئوية) مش على أقصى الحدود، وبيقول لو فيه عناصر بعيدة · v429·w47: «اقترح إزاحة» بقى اقتراح بس (90%+ وإلا مفيش حاجة)، مفيش أي تطبيق تلقائي، ومسح أي إزاحة محفوظة قديمة · v428·w46: تصحيح إهليلج مصر الأحمر (Helmert 1906 الصح) + تحويل datum الرسمي لـ WGS84 · v427·w45: «ظبط تلقائي» للقمر الصناعي (مطابقة خطوط الرسمة على حواف الصورة، وبيرفض لو التطابق مش واضح) · v426·w44: شريط الألوان السريع اتشال من شاشة الرسم — الألوان جوه تاب «اللون» بس · v425·w43: القمر الصناعي: «إزاحة الرسمة» بالمتر + «ظبط على نقطة» (نقطتين) + تصليح إشارة اللمسة على الخريطة وتصليح «معايرة» · v424·w42: اللون بيتطبق على طول من غير «✔ تأكيد النقطة» — على المحدد لو فيه تحديد · شريط ألوان سريع جوه شاشة الرسم · «تغيير خصائص» بيفتح كارت خصائص (لون/طبقة/نوع خط/سماكة) · «نقل لطابقة» زرار لوحده · v423: تحديد المقاس ومسحه و«مسح الكل» */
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

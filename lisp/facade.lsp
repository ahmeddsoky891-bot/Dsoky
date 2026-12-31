;; ============================================================
;;  FACADE SHIFT PRO  v1.0
;;  تعديل القوائم الرأسية للواجهات (إنشائية / ألومنيوم)
;;  الأمر: FACADE
;;  يعمل على أوتوكاد ومحرك التطبيق (موبايل) — بدون DCL ولا ActiveX
;; ============================================================
;;  بنية السجل (كل بند):
;;  0 رقم | 1 handle | 2 نوع | 3 اتجاه | 4 مم | 5-7 قديم E,N,Z
;;  8-10 جديد E,N,Z | 11-12 متجه الوحدة ux,uy | 13 معامل الوحدة
;;  14-15 مركز الدوران cx,cy | 16 زاوية الدوران (راديان)
;; ============================================================

;; ---------- أدوات ----------
(defun fsp-lt (a b) (minusp (- a b)))
(defun fsp-gt (a b) (minusp (- b a)))
(defun fsp-le (a b) (or (minusp (- a b)) (equal a b 0.000000001)))
(defun fsp-ge (a b) (or (minusp (- b a)) (equal a b 0.000000001)))
(defun fsp-r3 (v) (rtos (float v) 2 3))

(defun fsp-base (p1 p2)
  (cond
    ((fsp-lt (cadr p1) (cadr p2)) p1)
    ((fsp-lt (cadr p2) (cadr p1)) p2)
    ((fsp-le (caddr p1) (caddr p2)) p1)
    (T p2)))

(defun fsp-top (p1 p2)
  (if (equal p1 (fsp-base p1 p2) 0.000000001) p2 p1))

(defun fsp-vec (a b) (list (- (car b) (car a)) (- (cadr b) (cadr a)) (- (caddr b) (caddr a))))
(defun fsp-hlen (v) (sqrt (+ (* (car v) (car v)) (* (cadr v) (cadr v)))))

(defun fsp-norm (v / L)
  (setq L (fsp-hlen v))
  (if (fsp-le L 0.000000001)
    (list 1.0 0.0 0.0)
    (list (/ (float (car v)) L) (/ (float (cadr v)) L) 0.0)))

(defun fsp-left (u) (list (- (cadr u)) (car u) 0.0))
(defun fsp-right (u) (list (cadr u) (- (car u)) 0.0))
(defun fsp-mul (v k) (list (* (car v) k) (* (cadr v) k) 0.0))
(defun fsp-add (p v) (list (+ (car p) (car v)) (+ (cadr p) (cadr v)) (+ (caddr p) (caddr v))))

(defun fsp-rot (p c ang / dx dy cs sn)
  (setq dx (- (car p) (car c)))
  (setq dy (- (cadr p) (cadr c)))
  (setq cs (cos ang))
  (setq sn (sin ang))
  (list (+ (car c) (- (* dx cs) (* dy sn)))
        (+ (cadr c) (+ (* dx sn) (* dy cs)))
        (caddr p)))

(defun fsp-proj (p o u)
  (+ (* (- (car p) (car o)) (car u)) (* (- (cadr p) (cadr o)) (cadr u))))

;; ---------- قراءة القوائم ----------
(defun fsp-line-info (e / ed p10 p11)
  (if e
    (progn
      (setq ed (entget e))
      (setq p10 (cdr (assoc 10 ed)))
      (setq p11 (cdr (assoc 11 ed)))
      (if (and p10 p11)
        (list (cdr (assoc 5 ed)) (fsp-base p10 p11) (fsp-top p10 p11) (cdr (assoc 8 ed)))
        nil))
    nil))

(defun fsp-ins (item lst / out done x)
  (setq out nil done nil)
  (foreach x lst
    (if (and (null done) (fsp-lt (car item) (car x)))
      (progn (setq out (append out (list item x))) (setq done T))
      (setq out (append out (list x)))))
  (if done out (append out (list item))))

(defun fsp-collect (layer u o / ss i e info out)
  (setq out nil)
  (setq ss (ssget "X" (list (cons 0 "LINE") (cons 8 layer))))
  (if ss
    (progn
      (setq i 0)
      (repeat (sslength ss)
        (setq e (ssname ss i))
        (setq info (fsp-line-info e))
        (if info
          (setq out (fsp-ins (list (fsp-proj (nth 1 info) o u) info) out)))
        (setq i (1+ i)))))
  (fsp-unwrap out))

(defun fsp-unwrap (lst / res it)
  (setq res nil)
  (foreach it lst (setq res (append res (list (nth 1 it)))))
  res)

;; ---------- الحركة ----------
(defun fsp-move-ent (handle nb nt / ed e)
  (setq e (handent handle))
  (if e
    (progn
      (setq ed (entget e))
      (setq ed (subst (cons 10 nb) (assoc 10 ed) ed))
      (setq ed (subst (cons 11 nt) (assoc 11 ed) ed))
      (entmod ed)
      (entupd e)
      T)
    nil))

;; ---------- السجل ----------
(defun fsp-log-add (rec) (setq FSP-LOG (append FSP-LOG (list rec))))

(defun fsp-log-line (rec)
  (strcat (itoa (nth 0 rec)) ") " (nth 2 rec) " " (nth 3 rec)
          "  " (fsp-r3 (nth 4 rec)) " مم"
          "  E " (fsp-r3 (nth 8 rec)) "  N " (fsp-r3 (nth 9 rec))))

(defun fsp-log-text (rec)
  (strcat "البند رقم " (itoa (nth 0 rec)) "\n"
          "القائم: " (nth 1 rec) "\n"
          "نوع التعديل: " (nth 2 rec) "   الاتجاه: " (nth 3 rec) "\n"
          "المسافة: " (fsp-r3 (nth 4 rec)) " مم\n"
          "قديم:  E " (fsp-r3 (nth 5 rec)) "   N " (fsp-r3 (nth 6 rec)) "   Z " (fsp-r3 (nth 7 rec)) "\n"
          "جديد:  E " (fsp-r3 (nth 8 rec)) "   N " (fsp-r3 (nth 9 rec)) "   Z " (fsp-r3 (nth 10 rec))))

(defun fsp-log-show ( / s)
  (if (null FSP-LOG)
    (alert "السجل فاضي — لسه مفيش قوائم اتعدلت.")
    (progn
      (setq s "")
      (foreach rec FSP-LOG (setq s (strcat s (fsp-log-line rec) "\n")))
      (alert (strcat "سجل التعديلات (" (itoa (length FSP-LOG)) " بند)\n" s)))))

;; ---------- المعاينة ----------
(defun fsp-preview (rows n / s i)
  (setq s "" i 0)
  (foreach r rows
    (if (fsp-lt i 8)
      (setq s (strcat s (nth 0 r) ") " (nth 1 r)
                      "\n   قديم E " (fsp-r3 (nth 2 r)) " N " (fsp-r3 (nth 3 r))
                      "\n   جديد E " (fsp-r3 (nth 5 r)) " N " (fsp-r3 (nth 6 r)) "\n")))
    (setq i (1+ i)))
  (if (fsp-gt n 8)
    (setq s (strcat s "... و" (itoa (- n 8)) " قائم كمان بنفس الطريقة\n")))
  s)

;; ---------- الوحدة ----------
(defun fsp-unit-factor (unit mm)
  (cond ((= unit "m") (/ (float mm) 1000.0))
        ((= unit "cm") (/ (float mm) 10.0))
        (T (float mm))))

(defun fsp-mode-name (m)
  (cond ((= m "Fix") "محور ثابت") ((= m "Rot") "دوران") (T "واجهة كاملة")))

(defun fsp-dir-name (d)
  (cond ((= d "In") "داخل") ((= d "Out") "خارج") ((= d "Right") "يمين") ((= d "Left") "شمال") (T d)))

;; ---------- حساب الموضع الجديد ----------
(defun fsp-new-base (base top mode u nvec off mid fac ang cen / nb nt)
  (cond
    ((= mode "Rot")
     (list (fsp-rot base cen ang) (fsp-rot top cen ang)))
    ((= mode "Full")
     (list (fsp-add (fsp-add mid (fsp-mul (fsp-vec mid base) fac)) (fsp-mul nvec off))
           (fsp-add (fsp-add mid (fsp-mul (fsp-vec mid top) fac)) (fsp-mul nvec off))))
    (T
     (list (fsp-add base (fsp-mul nvec off))
           (fsp-add top (fsp-mul nvec off))))))

;; ---------- العملية ----------
(defun fsp-run (mode / e1 e2 i1 i2 u nvec lay mull unit am off dirName fac ang cen mid rows cnt ok rec nbnt nb nt row)
  (initget "m mm cm")
  (setq unit (getkword "وحدة الرسمة [m/mm/cm] - m: "))
  (if (null unit) (setq unit "m"))
  (setq e1 (entsel "اختار أول قائم في الواجهة"))
  (if (null e1) (alert "مفيش اختيار — رجعنا للقائمة.")
    (progn
      (setq e2 (entsel "اختار آخر قائم في الواجهة"))
      (if (null e2) (alert "مفيش اختيار — رجعنا للقائمة.")
        (progn
          (setq i1 (fsp-line-info (car e1)))
          (setq i2 (fsp-line-info (car e2)))
          (if (or (null i1) (null i2))
            (alert "اللي اختارته مش خط — لازم تختار قائم (خط).")
            (progn
              (setq u (fsp-norm (fsp-vec (nth 1 i1) (nth 1 i2))))
              (setq FSP-LASTU u) (setq FSP-UNIT unit)
              (setq nvec (fsp-left u))
              (setq lay (nth 3 i1))
              (setq mull (fsp-collect lay u (nth 1 i1)))
              (if (null mull)
                (alert "مفيش قوائم على الطبقة دي.")
                (progn
                  (initget "In Out Right Left")
                  (setq dirName (getkword "الاتجاه [Out/In/Right/Left] - Out: "))
                  (if (null dirName) (setq dirName "Out"))
                  (cond
                    ((or (= dirName "In") (= dirName "Right")) (setq nvec (fsp-right u)))
                    (T (setq nvec (fsp-left u))))
                  (if (= mode "Rot")
                    (progn
                      (setq ang (getreal "زاوية الدوران بالدرجات (موجب = عكس عقارب الساعة): "))
                      (if (null ang) (setq ang 0.0))
                      (setq ang (* ang (/ pi 180.0)))
                      (setq cen (getpoint "نقطة مركز الدوران: "))
                      (if (null cen) (setq cen (list 0.0 0.0 0.0)))
                      (setq off 0.0 am 0.0 fac 1.0))
                    (progn
                      (setq am (getreal "المسافة بالمليمتر (مثال 5): "))
                      (if (null am) (setq am 5.0))
                      (setq off (fsp-unit-factor unit am))
                      (setq fac 1.0)
                      (if (= mode "Full")
                        (progn
                          (setq fac (getreal "معامل المسافات بين القوائم (1 = بدون تغيير): "))
                          (if (null fac) (setq fac 1.0))))))
                  (setq mid (list (/ (+ (car (nth 1 i1)) (car (nth 1 i2))) 2.0)
                                  (/ (+ (cadr (nth 1 i1)) (cadr (nth 1 i2))) 2.0)
                                  0.0))
                  (setq rows nil cnt 0)
                  (foreach m mull
                    (setq nbnt (fsp-new-base (nth 1 m) (nth 2 m) mode u nvec off mid fac ang cen))
                    (setq cnt (1+ cnt))
                    (setq rows (append rows (list (list (itoa cnt) (nth 0 m)
                                                      (car (nth 1 m)) (cadr (nth 1 m)) (caddr (nth 1 m))
                                                      (car (car nbnt)) (cadr (car nbnt)) (caddr (car nbnt)))))))
                  (alert (strcat "معاينة قبل التنفيذ\n"
                                 "النوع: " (fsp-mode-name mode) "   الاتجاه: " (fsp-dir-name dirName) "\n"
                                 (if (= mode "Rot")
                                   (strcat "زاوية: " (fsp-r3 (/ (* ang 180.0) pi)) " درجة\n")
                                   (strcat "المسافة: " (fsp-r3 am) " مم = " (fsp-r3 off) " وحدة رسمة\n"))
                                 "عدد القوائم: " (itoa cnt) "\n\n"
                                 (fsp-preview rows cnt)))
                  (initget "Yes No")
                  (setq ok (getkword "تنفيذ التعديل؟ [Yes/No] - Yes: "))
                  (if (or (null ok) (= ok "Yes"))
                    (progn
                      (setq cnt 0)
                      (foreach m mull
                        (setq nbnt (fsp-new-base (nth 1 m) (nth 2 m) mode u nvec off mid fac ang cen))
                        (setq nb (car nbnt) nt (cadr nbnt))
                        (if (fsp-move-ent (nth 0 m) nb nt)
                          (progn
                            (setq cnt (1+ cnt))
                            (setq row (list cnt (nth 0 m) (fsp-mode-name mode) (fsp-dir-name dirName) am
                                            (car (nth 1 m)) (cadr (nth 1 m)) (caddr (nth 1 m))
                                            (car nb) (cadr nb) (caddr nb)
                                            (car nvec) (cadr nvec) (fsp-unit-factor unit 1.0)
                                            (car cen) (cadr cen) ang))
                            (fsp-log-add row)
                            (setq FSP-UNDO (cons (list (nth 0 m) (nth 1 m) (nth 2 m)) FSP-UNDO)))))
                      (setq FSP-REDO nil)
                      (alert (strcat "تم تعديل " (itoa cnt) " قائم.\nالسجل بقى " (itoa (length FSP-LOG)) " بند.")))
                    (alert "اتلغى — مفيش أي تغيير في الرسمة.")))))))))))
  (princ))

;; ---------- تعديل قائم واحد ----------
(defun fsp-run-one ( / e i u nvec dirName am off unit nbnt nb nt row)
  (setq e (entsel "اختار القائم اللي عايز تعدله"))
  (if (null e)
    (alert "مفيش اختيار.")
    (progn
      (setq i (fsp-line-info (car e)))
      (if (null i)
        (alert "اللي اختارته مش خط.")
        (progn
          (setq u (if FSP-LASTU FSP-LASTU (list 1.0 0.0 0.0)))
          (setq unit (if FSP-UNIT FSP-UNIT "m"))
          (initget "In Out Right Left")
          (setq dirName (getkword "الاتجاه [Out/In/Right/Left] - Out: "))
          (if (null dirName) (setq dirName "Out"))
          (cond
            ((or (= dirName "In") (= dirName "Right")) (setq nvec (fsp-right u)))
            (T (setq nvec (fsp-left u))))
          (setq am (getreal "المسافة بالمليمتر: "))
          (if (null am) (setq am 5.0))
          (setq off (fsp-unit-factor unit am))
          (setq nbnt (fsp-new-base (nth 1 i) (nth 2 i) "Fix" u nvec off nil 1.0 0.0 nil))
          (setq nb (car nbnt) nt (cadr nbnt))
          (alert (strcat "القائم " (nth 0 i) "
قديم: E " (fsp-r3 (car (nth 1 i))) " N " (fsp-r3 (cadr (nth 1 i)))
                         "
جديد: E " (fsp-r3 (car nb)) " N " (fsp-r3 (cadr nb))
                         "
(" (fsp-dir-name dirName) " " (fsp-r3 am) " مم)"))
          (initget "Yes No")
          (setq row (getkword "تنفيذ؟ [Yes/No] - Yes: "))
          (if (or (null row) (= row "Yes"))
            (if (fsp-move-ent (nth 0 i) nb nt)
              (progn
                (fsp-log-add (list (1+ (length FSP-LOG)) (nth 0 i) "فردي" (fsp-dir-name dirName) am
                                   (car (nth 1 i)) (cadr (nth 1 i)) (caddr (nth 1 i))
                                   (car nb) (cadr nb) (caddr nb)
                                   (car nvec) (cadr nvec) (fsp-unit-factor unit 1.0) 0.0 0.0 0.0))
                (setq FSP-UNDO (cons (list (nth 0 i) (nth 1 i) (nth 2 i)) FSP-UNDO))
                (setq FSP-REDO nil)
                (alert "اتعدل القائم واتضاف للسجل."))
              (alert "مقدرتش أعدل القائم."))
            (alert "اتلغى.")))))))

;; ---------- تراجع / إعادة ----------
(defun fsp-undo ( / item)
  (if (null FSP-UNDO)
    (alert "مفيش حاجة أتراجع عنها.")
    (progn
      (setq item (car FSP-UNDO))
      (setq FSP-UNDO (cdr FSP-UNDO))
      (if (fsp-move-ent (nth 0 item) (nth 1 item) (nth 2 item))
        (progn
          (setq FSP-REDO (cons item FSP-REDO))
          (alert (strcat "اترجع القائم " (nth 0 item) " لمكانه الأصلي.")))
        (alert "مقدرتش أرجّع القائم — يمكن اتمسح.")))))

(defun fsp-redo ( / item)
  (if (null FSP-REDO)
    (alert "مفيش حاجة أعيدها.")
    (progn
      (setq item (car FSP-REDO))
      (setq FSP-REDO (cdr FSP-REDO))
      (if (fsp-move-ent (nth 0 item) (nth 1 item) (nth 2 item))
        (progn (setq FSP-UNDO (cons item FSP-UNDO)) (alert "اتعاد آخر تعديل."))
        (alert "مقدرتش أعيد التعديل.")))))

;; ---------- تعديل بند من السجل ----------
(defun fsp-edit-entry ( / n rec handle nb nt newmm oldtop ch2)
  (if (null FSP-LOG)
    (alert "السجل فاضي.")
    (progn
      (fsp-log-show)
      (setq n (getint (strcat "رقم البند (1-" (itoa (length FSP-LOG)) "): ")))
      (if (or (null n) (fsp-lt n 1) (fsp-gt n (length FSP-LOG)))
        (alert "رقم غير صحيح.")
        (progn
          (setq rec (nth (1- n) FSP-LOG))
          (alert (strcat "تفاصيل البند\n" (fsp-log-text rec)))
          (setq newmm (getreal (strcat "المسافة الجديدة بالمليمتر (Enter = " (fsp-r3 (nth 4 rec)) "): ")))
          (if (null newmm) (setq newmm (nth 4 rec)))
          (setq handle (nth 1 rec))
          (if (= (nth 2 rec) "دوران")
            (alert "بند الدوران بيتعدل من القائمة الرئيسية بعملية جديدة — مسافة الدوران مش بتتعدل من هنا.")
            (progn
              (setq nb (list (+ (nth 5 rec) (* (nth 11 rec) (* newmm (nth 13 rec))))
                             (+ (nth 6 rec) (* (nth 12 rec) (* newmm (nth 13 rec))))
                             (nth 7 rec)))
              (setq oldtop (fsp-line-info (handent handle)))
              (if (null oldtop)
                (alert "القائم مش موجود في الرسمة.")
                (progn
                  (setq nt (list (+ (car nb) (- (car (nth 2 oldtop)) (car (nth 1 oldtop))))
                                 (+ (cadr nb) (- (cadr (nth 2 oldtop)) (cadr (nth 1 oldtop))))
                                 (caddr (nth 2 oldtop))))
                  (alert (strcat "هيتحرك القائم " handle " لـ E " (fsp-r3 (car nb)) " N " (fsp-r3 (cadr nb))))
                  (initget "Yes No")
                  (setq ch2 (getkword "تنفيذ؟ [Yes/No] - Yes: "))
                  (if (or (null ch2) (= ch2 "Yes"))
                    (if (fsp-move-ent handle nb nt)
                      (progn
                        (fsp-log-add (list (1+ (length FSP-LOG)) handle (nth 2 rec) (nth 3 rec) newmm
                                           (nth 5 rec) (nth 6 rec) (nth 7 rec)
                                           (car nb) (cadr nb) (caddr nb)
                                           (nth 11 rec) (nth 12 rec) (nth 13 rec) 0.0 0.0 0.0))
                        (setq FSP-UNDO (cons (list handle (nth 1 oldtop) (nth 2 oldtop)) FSP-UNDO))
                        (alert "اتعدل واتضاف بند جديد للسجل."))
                      (alert "مقدرتش أعدل القائم."))
                    (alert "اتلغى."))))))))))
  (princ))

;; ---------- تصدير ----------
(defun fsp-export ( / f fn)
  (setq fn (getstring "اسم ملف التقرير [facade_report.csv]: "))
  (if (= fn "") (setq fn "facade_report.csv"))
  (setq f (open fn "w"))
  (if (null f)
    (alert "مقدرتش أفتح الملف للكتابة.")
    (progn
      (write-line "no,handle,type,dir,offset_mm,oldE,oldN,oldZ,newE,newN,newZ" f)
      (foreach rec FSP-LOG
        (write-line (strcat (itoa (nth 0 rec)) "," (nth 1 rec) "," (nth 2 rec) "," (nth 3 rec) ","
                            (fsp-r3 (nth 4 rec)) "," (fsp-r3 (nth 5 rec)) "," (fsp-r3 (nth 6 rec)) "," (fsp-r3 (nth 7 rec)) ","
                            (fsp-r3 (nth 8 rec)) "," (fsp-r3 (nth 9 rec)) "," (fsp-r3 (nth 10 rec))) f))
      (close f)
      (alert (strcat "اتحفظ التقرير: " fn "\nعدد البنود: " (itoa (length FSP-LOG)))))))

;; ---------- القائمة ----------
(defun c:FACADE ( / ch go)
  (setq FSP-LOG nil FSP-UNDO nil FSP-REDO nil)
  (alert "FACADE SHIFT PRO v1.0\nتعديل القوائم الرأسية للواجهات\n\nالخطوات: نوع التعديل ← أول وآخر قائم ← الاتجاه ← المسافة ← معاينة ← تنفيذ")
  (setq go T)
  (while go
    (initget "New One Log Entry Undo Redo Save End")
    (setq ch (getkword "القائمة [New/One=قائم واحد/Log/Entry/Undo/Redo/Save/End] - New: "))
    (cond
      ((or (null ch) (= ch "New"))
       (initget "Fix Rot Full")
       (setq ch (getkword "نوع التعديل [Fix=محور ثابت / Rot=دوران / Full=واجهة كاملة] - Fix: "))
       (if (null ch) (setq ch "Fix"))
       (fsp-run ch))
      ((= ch "One") (fsp-run-one))
      ((= ch "Log") (fsp-log-show))
      ((= ch "Entry") (fsp-edit-entry))
      ((= ch "Undo") (fsp-undo))
      ((= ch "Redo") (fsp-redo))
      ((= ch "Save") (fsp-export))
      (T (setq go nil))))
  (alert (strcat "انتهت الجلسة. بنود السجل: " (itoa (length FSP-LOG))))
  (princ))
;; ============================================================

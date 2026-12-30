;;; =====================================================================
;;;  Dsoky Surveyor  -  FADJ  :  تعديل ثابتة واجهة (على محور أو على محاور)
;;;
;;;  وضعين:
;;;    Dir  = إزاحة على اتجاه الواجهة: ALONG (على الاتجاه) + ACROSS (عمودي)
;;;           بتحدد اتجاه الواجهة بنقطتين D1 و D2 — ينفع للواجهات المش مستقيمة
;;;    Axis = إزاحة على المحاور: ΔX و ΔY مباشرة
;;;
;;;  الاستخدام:
;;;    1) اكتب FADJ → اختار وحدة الرسمة (m / mm / cm)
;;;    2) اختار Dir أو Axis
;;;       Dir : دوس نقطتين على اتجاه الواجهة (من D1 لـ D2)
;;;             ثم ALONG (بالموجب ناحية D2) و ACROSS (بالموجب شمال الاتجاه)
;;;       Axis: اكتب ΔX (بالموجب يمين) و ΔY (بالموجب فوق)
;;;    3) دوس على النقط اللي عايز تعدلها — و«خلصت / Enter» لما تخلص
;;;
;;;  الناتج: لكل نقطة سهم من المكان القديم للجديد + دايرة + وصف بالكلام
;;;  لاتجاه الإزاحة (يمين/شمال/داخل/خارج بالمليمتر) + الإحداثي الجديد،
;;;  وسطر اصطلاح على الرسمة، وملف dsoky-shift.csv
;;;  الأمر بيحسب ويرسم العلامات بس — مش بيعدّل عناصر الرسمة.
;;; =====================================================================

(defun fadj-new (p ux uy al ac)
  (list (+ (car p) (* al ux) (* ac (- uy)))
        (+ (cadr p) (* al uy) (* ac ux))))

(defun fadj-txt (x y h s)
  (entmake (list (cons 0 "TEXT") (cons 8 "SHIFT") (cons 10 (list x y)) (cons 40 h) (cons 1 s))))
(defun fadj-ln (p q lay)
  (entmake (list (cons 0 "LINE") (cons 8 lay) (cons 10 (list (car p) (cadr p))) (cons 11 (list (car q) (cadr q))))))
(defun fadj-cir (p r)
  (entmake (list (cons 0 "CIRCLE") (cons 8 "SHIFT") (cons 10 (list (car p) (cadr p))) (cons 40 r))))

;; رقم من غير أصفار زيادة: 8 بدل 8.0
(defun fadj-n (v / s)
  (setq s (rtos v 2 1))
  (if (= (substr s (- (strlen s) 1) 2) ".0") (substr s 1 (- (strlen s) 2)) s))

(defun fadj-mm (v uf) (* v uf 1000.0))

;; وصف بالكلام: وضع اتجاه الواجهة
(defun fadj-ph (al ac uf / s a b)
  (setq a (fadj-mm al uf) b (fadj-mm ac uf) s "")
  (if (> (abs a) 0.05)
    (setq s (strcat (if (> a 0) "يمين " "شمال ") (fadj-n (abs a)) " مم")))
  (if (> (abs b) 0.05)
    (setq s (strcat s (if (> (strlen s) 0) " · " "") (if (> b 0) "داخل " "خارج ") (fadj-n (abs b)) " مم")))
  (if (= (strlen s) 0) (setq s "من غير إزاحة"))
  s)

;; وصف بالكلام: وضع المحاور
(defun fadj-ax (lbl v uf posw negw / m)
  (setq m (fadj-mm v uf))
  (if (< (abs m) 0.05)
    (strcat lbl " صفر")
    (strcat lbl " " (fadj-n (abs m)) " مم " (if (> m 0) posw negw))))

(defun fadj-ph2 (dx dy uf)
  (strcat "تحرك في " (fadj-ax "X" dx uf "يمين" "شمال") " · في " (fadj-ax "Y" dy uf "فوق" "تحت")))

;; الوصف المختصر اللي بيتكتب على الرسمة جنب كل نقطة
(defun fadj-short (md al ac uf)
  (if (= md "axis")
    (strcat (fadj-ax "X" al uf "يمين" "شمال") " · " (fadj-ax "Y" ac uf "فوق" "تحت"))
    (fadj-ph al ac uf)))

;; سطر الاصطلاح اللي بيتكتب فوق العلامات
(defun fadj-leg (md al ac uf)
  (if (= md "axis")
    (strcat "الإزاحة: " (fadj-ph2 al ac uf) "  (+X يمين · +Y فوق)")
    "+ALONG = يمين (ناحية D2) · +ACROSS = داخل (شمال اتجاه D1→D2) · السالب = العكس"))

;; اختيار النقط والحساب والرسم والتصدير
(defun fadj-go (ux uy al ac uf md / p q i n h span f PTS X1 X2 Y1 Y2 ph tx)
  (setq n 0)
  (while (setq p (getpoint "دوس النقطة اللي عايز إحداثيها الجديد — «خلصت / Enter» لما تخلص"))
    (setq PTS (cons p PTS))
    (setq n (1+ n))
    (setq q (fadj-new p ux uy al ac))
    (setq ph (if (= md "axis") (fadj-ph2 al ac uf) (fadj-ph al ac uf)))
    (if (or (null X1) (< (car p) X1)) (setq X1 (car p)))
    (if (or (null X2) (> (car p) X2)) (setq X2 (car p)))
    (if (or (null Y1) (< (cadr p) Y1)) (setq Y1 (cadr p)))
    (if (or (null Y2) (> (cadr p) Y2)) (setq Y2 (cadr p)))
    (princ (strcat "\n" (itoa n) ") " ph "  ← قديم E=" (rtos (car p) 2 3) " N=" (rtos (cadr p) 2 3)
                   " · جديد E=" (rtos (car q) 2 3) " N=" (rtos (cadr q) 2 3))))
  (if (< n 1)
    (princ "\nمفيش نقط اتاختارت — مفيش تعديل.")
    (progn
      (setq span (max (- X2 X1) (- Y2 Y1)))
      (if (< span 0.000001) (setq span 1.0))
      (setq h (/ span 24.0))
      (fadj-txt X1 (+ Y2 (* 7.5 h)) (* 0.9 h) (fadj-leg md al ac uf))
      (setq i 0)
      (while (< i n)
        (setq p (nth i PTS))
        (setq q (fadj-new p ux uy al ac))
        (fadj-ln p q "SHIFT")
        (fadj-cir q (* 0.6 h))
        (fadj-txt (+ (car q) (* 0.7 h)) (+ (cadr q) (* 1.3 h)) (* 0.72 h)
                  (strcat "E " (rtos (car q) 2 3) "  N " (rtos (cadr q) 2 3)))
        (fadj-txt (+ (car q) (* 0.7 h))
                  (+ (cadr q) (if (= (rem i 2) 0) (* 2.7 h) (* 5.2 h)))
                  (* 0.85 h)
                  (strcat (itoa (1+ i)) ") " (fadj-short md al ac uf)))
        (setq i (1+ i)))
      (setq f (open "dsoky-shift.csv" "w"))
      (if f
        (progn
          (write-line "POINT,E_OLD,N_OLD,E_NEW,N_NEW,DE,DN,DESC" f)
          (setq i 0)
          (while (< i n)
            (setq p (nth i PTS))
            (setq q (fadj-new p ux uy al ac))
            (setq ph (if (= md "axis") (fadj-ph2 al ac uf) (fadj-ph al ac uf)))
            (write-line (strcat (itoa (1+ i)) "," (rtos (car p) 2 3) "," (rtos (cadr p) 2 3) ","
                                (rtos (car q) 2 3) "," (rtos (cadr q) 2 3) ","
                                (rtos (- (car q) (car p)) 2 3) "," (rtos (- (cadr q) (cadr p)) 2 3) ","
                                ph) f)
            (setq i (1+ i)))
          (close f)))
      (princ (strcat "\nتم: " (itoa n) " نقطة · "
                     (if (= md "axis") (fadj-ph2 al ac uf) (fadj-ph al ac uf))
                     " · العلامات على الرسمة + ملف dsoky-shift.csv")))))

;; =====================  الأمر  =====================
(defun c:FADJ ( / uq uf mode d1 d2 dd ux uy al ac)
  (initget "m mm cm")
  (setq uq (getkword "وحدة الرسمة؟ [m = متر / mm = ملليمتر / cm = سنتيمتر]"))
  (setq uf (cond ((= uq "mm") 0.001) ((= uq "cm") 0.01) (T 1.0)))
  (initget "Dir Axis")
  (setq mode (getkword "الإزاحة على إيه؟ [Dir = اتجاه الواجهة / Axis = محاور X و Y]"))
  (if (= mode "Axis")
    (progn
      (setq al (getreal "إزاحة X (ΔX) — بالموجب يمين"))
      (if (null al) (setq al 0.0))
      (setq ac (getreal "إزاحة Y (ΔY) — بالموجب فوق"))
      (if (null ac) (setq ac 0.0))
      (princ (strcat "\n" (fadj-ph2 al ac uf)))
      (fadj-go 1.0 0.0 al ac uf "axis"))
    (progn
      (princ "\nFADJ: تعديل ثابتة على اتجاه الواجهة — دوس نقطتين على الاتجاه.")
      (setq d1 (getpoint "دوس النقطة الأولى (D1) على اتجاه الواجهة"))
      (setq d2 (if d1 (getpoint "دوس النقطة التانية (D2) على نفس الاتجاه") nil))
      (setq dd (if d2 (distance d1 d2) 0.0))
      (cond
        ((null d1) (princ "\nاتلغى — محتاج نقطتين للاتجاه."))
        ((null d2) (princ "\nاتلغى — محتاج النقطة التانية."))
        ((< dd 0.000001) (princ "\nالنقطتين فوق بعض — اختار نقطتين متباعدتين."))
        (T
          (setq ux (/ (- (car d2) (car d1)) dd))
          (setq uy (/ (- (cadr d2) (cadr d1)) dd))
          (setq al (getreal "الإزاحة على الاتجاه ALONG (بالموجب ناحية D2)"))
          (if (null al) (setq al 0.0))
          (setq ac (getreal "الإزاحة العمودية ACROSS (بالموجب شمال الاتجاه)"))
          (if (null ac) (setq ac 0.0))
          (princ (strcat "\n" (fadj-ph al ac uf)))
          (fadj-ln d1 d2 "SHIFT-AXIS")
          (fadj-go ux uy al ac uf "dir")))))
  (princ))

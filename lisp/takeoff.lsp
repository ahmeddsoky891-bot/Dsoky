;;; =====================================================================
;;;  Dsoky Surveyor  -  QTOFF  :  حساب كميات / Quantity take-off
;;;  يشتغل جوه محرك الليسب بتاع التطبيق وكمان في أوتوكاد
;;;
;;;  الاستخدام:
;;;    1) اكتب QTOFF
;;;    2) اختار وحدة الرسمة (m / mm / cm)
;;;    3) دوس على العناصر: خطوط - بوليلاين - دواير - أقواس - هاتش
;;;       (البوليلاين بيسألك مقفول ولا لأ عشان يحسب المساحة)
;;;    4) لما تخلص: دوس على أي عنصر اتحدد قبل كده
;;;       (في أوتوكاد: Enter عادي)
;;;
;;;  الناتج: عدد + مجموع أطوال بالمتر الطولي + مجموع مساحات بالمتر المربع
;;;          لكل layer، وجدول مرسوم على الرسمة + ملف CSV
;;; =====================================================================

(setq QTO:PI 3.14159265358979)

;; كل نقط (10) في قائمة الكيان
(defun qto-pts (d / i n r it)
  (setq i 0 n (length d) r nil)
  (while (< i n)
    (setq it (nth i d))
    (if (= (car it) 10) (setq r (cons (cdr it) r)))
    (setq i (1+ i)))
  (reverse r))

;; طول محيط بوليلاين
(defun qto-perim (pts cl / i n s)
  (setq i 0 n (length pts) s 0.0)
  (while (< i (1- n))
    (setq s (+ s (distance (nth i pts) (nth (1+ i) pts))))
    (setq i (1+ i)))
  (if (and cl (> n 2))
    (setq s (+ s (distance (nth 0 pts) (nth (1- n) pts)))))
  s)

;; مساحة بوليلاين مقفول (شعاعي)
(defun qto-area (pts / i n s p q)
  (setq i 0 n (length pts) s 0.0)
  (while (< i n)
    (setq p (nth i pts) q (nth (rem (1+ i) n) pts))
    (setq s (+ s (- (* (car p) (cadr q)) (* (car q) (cadr p)))))
    (setq i (1+ i)))
  (abs (/ s 2.0)))

;; هل البوليلاين مقفول؟
(defun qto-closed (d pts / c70 k)
  (setq c70 (assoc 70 d))
  (if c70
    (if (= 1 (rem (cdr c70) 2)) T nil)
    (if (> (length pts) 2)
      (< (distance (nth 0 pts) (nth (1- (length pts)) pts)) 0.000001)
      nil)))

;; ضيف سطر layer في جدول التجميع: (layer count length area)
(defun qto-add (lay len are / i n r found out)
  (setq i 0 n (length QTO:ROWS) found nil out nil)
  (while (< i n)
    (setq r (nth i QTO:ROWS))
    (if (= (car r) lay)
      (progn
        (setq found T)
        (setq out (cons (list lay (1+ (cadr r)) (+ (caddr r) len) (+ (cadddr r) are)) out)))
      (setq out (cons r out)))
    (setq i (1+ i)))
  (if (not found) (setq out (cons (list lay 1 len are) out)))
  (setq QTO:ROWS (reverse out)))

;; حدود العناصر المختارة
(defun qto-bb (p / )
  (if p
    (progn
      (if (or (null QTO:X1) (< (car p) QTO:X1)) (setq QTO:X1 (car p)))
      (if (or (null QTO:X2) (> (car p) QTO:X2)) (setq QTO:X2 (car p)))
      (if (or (null QTO:Y1) (< (cadr p) QTO:Y1)) (setq QTO:Y1 (cadr p)))
      (if (or (null QTO:Y2) (> (cadr p) QTO:Y2)) (setq QTO:Y2 (cadr p))))))

(defun qto-bbps (pts / i n)
  (setq i 0 n (length pts))
  (while (< i n) (qto-bb (nth i pts)) (setq i (1+ i))))

;; --- رسم الجدول ---
(defun qto-txt (x y h s)
  (entmake (list (cons 0 "TEXT") (cons 8 "QTO") (cons 10 (list x y)) (cons 40 h) (cons 1 s))))
(defun qto-ln (x1 y1 x2 y2)
  (entmake (list (cons 0 "LINE") (cons 8 "QTO") (cons 10 (list x1 y1)) (cons 11 (list x2 y2)))))
(defun qto-rect (x1 y1 x2 y2)
  (entmake (list (cons 0 "LWPOLYLINE") (cons 8 "QTO") (cons 70 1)
                 (cons 10 (list x1 y1)) (cons 10 (list x2 y1))
                 (cons 10 (list x2 y2)) (cons 10 (list x1 y2)))))

(defun qto-draw (uf / span h x0 yt rh xc1 xc2 xc3 xr y i n r totn totl tota tt)
  (setq span (max (- QTO:X2 QTO:X1) (- QTO:Y2 QTO:Y1)))
  (if (< span 0.000001) (setq span 1.0))
  (setq h (/ span 34.0))
  (setq x0 (+ QTO:X2 (* 3.0 h)))
  (setq yt (+ QTO:Y2 (* 2.0 h)))
  (setq rh (* 1.9 h))
  (setq xc1 (+ x0 (* 11.0 h)))
  (setq xc2 (+ x0 (* 16.0 h)))
  (setq xc3 (+ x0 (* 26.0 h)))
  (setq xr (+ x0 (* 36.0 h)))
  (setq y (- yt rh))
  (qto-rect (- x0 h) (+ yt (* 0.9 h)) xr (- y (* (1+ (length QTO:ROWS)) rh) (* 1.4 h)))
  (qto-txt x0 (+ yt (* 1.7 h)) (* 1.25 h) (strcat "TAKEOFF  QTOFF   unit: " (qto-uname uf)))
  (qto-txt x0 y h "LAYER")
  (qto-txt xc1 y h "COUNT")
  (qto-txt xc2 y h "LENGTH m")
  (qto-txt xc3 y h "AREA m2")
  (qto-ln (- x0 h) (- y (* 0.45 h)) xr (- y (* 0.45 h)))
  (setq i 0 n (length QTO:ROWS) totn 0 totl 0.0 tota 0.0)
  (while (< i n)
    (setq r (nth i QTO:ROWS))
    (setq y (- y rh))
    (qto-txt x0 y h (car r))
    (qto-txt xc1 y h (itoa (cadr r)))
    (qto-txt xc2 y h (rtos (caddr r) 2 3))
    (qto-txt xc3 y h (rtos (cadddr r) 2 2))
    (setq totn (+ totn (cadr r)))
    (setq totl (+ totl (caddr r)))
    (setq tota (+ tota (cadddr r)))
    (setq i (1+ i)))
  (setq y (- y rh))
  (qto-ln (- x0 h) (+ y (* 1.0 h)) xr (+ y (* 1.0 h)))
  (qto-txt x0 (- y (* 0.15 h)) h "TOTAL")
  (qto-txt xc1 (- y (* 0.15 h)) h (itoa totn))
  (qto-txt xc2 (- y (* 0.15 h)) h (rtos totl 2 3))
  (qto-txt xc3 (- y (* 0.15 h)) h (rtos tota 2 2))
  (list totn totl tota))

(defun qto-uname (uf)
  (cond ((= uf 0.001) "mm") ((= uf 0.01) "cm") (T "m")))

;; --- CSV ---
(defun qto-csv (uf / f i n r totn totl tota)
  (setq f (open "dsoky-takeoff.csv" "w"))
  (if f
    (progn
      (write-line "LAYER,COUNT,LENGTH_M,AREA_M2" f)
      (setq i 0 n (length QTO:ROWS) totn 0 totl 0.0 tota 0.0)
      (while (< i n)
        (setq r (nth i QTO:ROWS))
        (write-line (strcat (car r) "," (itoa (cadr r)) ","
                            (rtos (caddr r) 2 3) "," (rtos (cadddr r) 2 2)) f)
        (setq totn (+ totn (cadr r)) totl (+ totl (caddr r)) tota (+ tota (cadddr r)))
        (setq i (1+ i)))
      (write-line (strcat "TOTAL," (itoa totn) "," (rtos totl 2 3) "," (rtos tota 2 2)) f)
      (close f)
      T)
    nil))

;; مجموع عمود في جدول التجميع (2=عدد 3=أطوال 4=مساحات)
(defun qto-tot (k / i n r s)
  (setq i 0 n (length QTO:ROWS) s 0)
  (while (< i n)
    (setq r (nth i QTO:ROWS))
    (setq s (+ s (if (= k 2) (cadr r) (if (= k 3) (caddr r) (cadddr r)))))
    (setq i (1+ i)))
  s)

;; =====================  الأمر  =====================
(defun c:QTOFF ( / sel sh d typ lay pts cl r c a1 a2 len are uf uq stop n)
  (setq QTO:ROWS nil QTO:PICKED nil QTO:X1 nil QTO:X2 nil QTO:Y1 nil QTO:Y2 nil)
  (initget "m mm cm")
  (setq uq (getkword "وحدة الرسمة؟ [m = متر / mm = ملليمتر / cm = سنتيمتر]"))
  (setq uf (cond ((= uq "mm") 0.001) ((= uq "cm") 0.01) (T 1.0)))
  (princ "\nQTOFF: دوس على العناصر — ولما تخلص دوس على أي عنصر اتحدد قبل كده (في أوتوكاد: Enter).")
  (setq stop nil n 0)
  (while (and (not stop) (setq sel (entsel)))
    (setq sh (car sel))
    (if (member sh QTO:PICKED)
      (setq stop T)
      (progn
        (setq QTO:PICKED (cons sh QTO:PICKED))
        (setq d (entget sh) typ (cdr (assoc 0 d)) lay (cdr (assoc 8 d)))
        (if (null lay) (setq lay "0"))
        (setq len 0.0 are 0.0)
        (cond
          ((= typ "LINE")
           (qto-bb (cdr (assoc 10 d))) (qto-bb (cdr (assoc 11 d)))
           (setq len (distance (cdr (assoc 10 d)) (cdr (assoc 11 d)))))
          ((or (= typ "LWPOLYLINE") (= typ "POLYLINE"))
           (setq pts (qto-pts d))
           (qto-bbps pts)
           (setq cl (qto-closed d pts))
           (if (null (assoc 70 d))
             (progn
               (initget "Yes No")
               (if (= (getkword "البوليلاين ده مقفول؟ [Yes/No]") "Yes") (setq cl T))))
           (setq len (qto-perim pts cl))
           (if cl (setq are (qto-area pts))))
          ((= typ "CIRCLE")
           (setq r (cdr (assoc 40 d)) c (cdr (assoc 10 d)))
           (qto-bb (list (- (car c) r) (- (cadr c) r)))
           (qto-bb (list (+ (car c) r) (+ (cadr c) r)))
           (setq len (* 2.0 QTO:PI r) are (* QTO:PI r r)))
          ((= typ "ARC")
           (setq r (cdr (assoc 40 d)) c (cdr (assoc 10 d)))
           (qto-bb (list (- (car c) r) (- (cadr c) r)))
           (qto-bb (list (+ (car c) r) (+ (cadr c) r)))
           (setq a1 (assoc 50 d) a2 (assoc 51 d))
           (if (and a1 a2)
             (progn
               (setq a1 (cdr a1) a2 (cdr a2))
               (if (< a2 a1) (setq a2 (+ a2 (* 2.0 QTO:PI))))
               (setq len (* r (- a2 a1))))
             (setq len 0.0)))
          (T (setq len nil)))
        (if (null len)
          (princ (strcat "\nالعنصر (" typ ") مش داخل في الكميات — اتخطى."))
          (progn
            (if (= lay "QTO")
              (princ "\nده جدول الليسب نفسه — اتخطى.")
              (progn
                (qto-add lay (* len uf) (* are uf uf))
                (setq n (1+ n))
                (princ (strcat "\n" (itoa n) ") " typ " · " lay " · طول " (rtos (* len uf) 2 3)
                               " م · مساحة " (rtos (* are uf uf) 2 2) " م²")))))))))
  (if (< (length QTO:ROWS) 1)
    (princ "\nمفيش عناصر اتحددت — مفيش كميات.")
    (progn
      (qto-draw uf)
      (qto-csv uf)
      (princ (strcat "\nتم: " (itoa n) " عنصر · إجمالي الأطوال " (rtos (qto-tot 2) 2 3)
                     " متر طولي · إجمالي المساحات " (rtos (qto-tot 3) 2 2)
                     " م² · الجدول على الرسمة + ملف dsoky-takeoff.csv"))))
  (princ))

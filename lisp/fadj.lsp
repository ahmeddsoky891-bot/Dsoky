;;; =====================================================================
;;;  Dsoky Surveyor  -  FADJ  :  تعديل ثابتة واجهة على محور
;;;  للواجهات المش مستقيمة: بتحدد اتجاه الواجهة بنقطتين، وتدخل إزاحة
;;;  على الاتجاه (ALONG) وإزاحة عمودية (ACROSS)، وتختار أي عدد نقط،
;;;  وبيطلع لك الإحداثي القديم والجديد (E/N) لكل نقطة.
;;;  يشتغل جوه محرك الليسب بتاع التطبيق وكمان في أوتوكاد.
;;;
;;;  الاستخدام:
;;;    1) اكتب FADJ
;;;    2) دوس نقطتين على اتجاه الواجهة (D1 ثم D2) — الاتجاه من D1 لـ D2
;;;    3) اكتب ALONG (على الاتجاه) و ACROSS (عمودي عليه)
;;;       ALONG بالموجب = ناحية D2   |   ACROSS بالموجب = شمال الاتجاه
;;;       الإزاحة بوحدة الرسمة (لو الرسمة بالمتر: 0.002 = 2 مم)
;;;    4) دوس على النقط اللي عايز تعدلها — و«خلصت / Enter» لما تخلص
;;;
;;;  الناتج: سهم من المكان القديم للجديد + الإحداثي الجديد مكتوب على
;;;          الرسمة + ملف CSV بالإحداثيين. الأوامر بتحسب وترسم العلامات
;;;          بس — مش بتعدّل عناصر الرسمة.
;;; =====================================================================

;; النقطة الجديدة بعد الإزاحة
(defun fadj-new (p ux uy al ac)
  (list (+ (car p) (* al ux) (* ac (- uy)))
        (+ (cadr p) (* al uy) (* ac ux))))

(defun fadj-txt (x y h s)
  (entmake (list (cons 0 "TEXT") (cons 8 "SHIFT") (cons 10 (list x y)) (cons 40 h) (cons 1 s))))
(defun fadj-ln (p q lay)
  (entmake (list (cons 0 "LINE") (cons 8 lay) (cons 10 (list (car p) (cadr p))) (cons 11 (list (car q) (cadr q))))))
(defun fadj-cir (p r)
  (entmake (list (cons 0 "CIRCLE") (cons 8 "SHIFT") (cons 10 (list (car p) (cadr p))) (cons 40 r))))

;; =====================  الأمر  =====================
(defun c:FADJ ( / d1 d2 ux uy dd al ac p q i n h span f PTS X1 X2 Y1 Y2)
  (princ "\nFADJ: تعديل ثابتة على محور — دوس نقطتين على اتجاه الواجهة.")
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
      (princ (strcat "\nالاتجاه " (rtos ux 2 4) "," (rtos uy 2 4)
                     " · ALONG " (rtos al 2 4) " · ACROSS " (rtos ac 2 4)))
      (fadj-ln d1 d2 "SHIFT-AXIS")
      (setq n 0)
      (while (setq p (getpoint "دوس النقطة اللي عايز إحداثيها الجديد — «خلصت / Enter» لما تخلص"))
        (setq PTS (cons p PTS))
        (setq n (1+ n))
        (setq q (fadj-new p ux uy al ac))
        (if (or (null X1) (< (car p) X1)) (setq X1 (car p)))
        (if (or (null X2) (> (car p) X2)) (setq X2 (car p)))
        (if (or (null Y1) (< (cadr p) Y1)) (setq Y1 (cadr p)))
        (if (or (null Y2) (> (cadr p) Y2)) (setq Y2 (cadr p)))
        (princ (strcat "\n" (itoa n) ") قديم E=" (rtos (car p) 2 3) " N=" (rtos (cadr p) 2 3)
                       "  ←  جديد E=" (rtos (car q) 2 3) " N=" (rtos (cadr q) 2 3))))
      (if (< n 1)
        (princ "\nمفيش نقط اتاختارت — مفيش تعديل.")
        (progn
          (setq span (max (- X2 X1) (- Y2 Y1)))
          (if (< span 0.000001) (setq span 1.0))
          (setq h (/ span 45.0))
          (setq i 0)
          (while (< i n)
            (setq p (nth i PTS))
            (setq q (fadj-new p ux uy al ac))
            (fadj-ln p q "SHIFT")
            (fadj-cir q (* 0.6 h))
            (fadj-txt (+ (car q) h) (+ (cadr q) (* 0.8 h)) h
                      (strcat "E " (rtos (car q) 2 3) "  N " (rtos (cadr q) 2 3)))
            (setq i (1+ i)))
          (setq f (open "dsoky-shift.csv" "w"))
          (if f
            (progn
              (write-line "POINT,E_OLD,N_OLD,E_NEW,N_NEW,DE,DN" f)
              (setq i 0)
              (while (< i n)
                (setq p (nth i PTS))
                (setq q (fadj-new p ux uy al ac))
                (write-line (strcat (itoa (1+ i)) "," (rtos (car p) 2 3) "," (rtos (cadr p) 2 3) ","
                                    (rtos (car q) 2 3) "," (rtos (cadr q) 2 3) ","
                                    (rtos (- (car q) (car p)) 2 3) "," (rtos (- (cadr q) (cadr p)) 2 3)) f)
                (setq i (1+ i)))
              (close f)))
          (princ (strcat "\nتم: " (itoa n) " نقطة · ALONG " (rtos al 2 4) " · ACROSS " (rtos ac 2 4)
                         " · العلامات على الرسمة + ملف dsoky-shift.csv"))))))
  (princ))

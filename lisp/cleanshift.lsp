; CLEANSHIFT - يمسح كل آثار ليسب SHIFT القديم
; بيمسح أي عنصر على طبقة SHIFT أو SHIFT-AXIS أو أي طبقة بتبدأ بـ SHIFT
; وبيقولك اتمسح كام عنصر وعلى أي طبقات، وبيسيب باقي الرسمة زي ما هي
(defun c:CLEANSHIFT ( / ss i e n lays lay before after)
  (setq n 0 lays "")
  (setq before (if (ssget "X") (sslength (ssget "X")) 0))
  (foreach lay (list "SHIFT" "SHIFT-AXIS" "SHIFT*")
    (setq ss (ssget "X" (list (cons 8 lay))))
    (if ss
      (progn
        (if (= (vl-string-search (strcase lay) (strcase lays)) nil)
          (setq lays (strcat lays (if (= lays "") "" " + ") lay)))
        (setq i 0)
        (repeat (sslength ss)
          (setq e (ssname ss i))
          (if e (progn (entdel e) (setq n (1+ n))))
          (setq i (1+ i))
        )
      )
    )
  )
  (setq after (if (ssget "X") (sslength (ssget "X")) 0))
  (setq CSCOUNT n)
  (alert (strcat "CLEANSHIFT"
                 "\nاتمسح: " (itoa n) " عنصر"
                 (if (= lays "") "" (strcat "\nالطبقات: " lays))
                 "\nعناصر الرسمة: " (itoa before) " قبل، " (itoa after) " بعد"))
  (princ)
)

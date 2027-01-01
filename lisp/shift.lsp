;; DSOKY SHIFT v4 - facade shift (direction-proof)
;; Out/In always land on the same physical side, whichever end of the facade you pick first.
;; Plain AutoLISP only: runs on AutoCAD 2014 and in the Dsoky app LISP engine.
;; (no DCL, no ActiveX, no vl-* functions)

(defun c:SHIFT ( / d1 d2 tmp dx dy dd ux uy
                   pin sx sy sgn outx outy inTxt outTxt
                   kw am v al ac p q nx ny out n )

  (setq d1 (getpoint "\nPick point 1 (first column): "))
  (if d1 (setq d1 (trans d1 1 0)))
  (setq d2 (if d1 (getpoint "\nPick point 2 (along the facade): ")))
  (if d2 (setq d2 (trans d2 1 0)))

  (if (and d1 d2)
    (progn

      ;; ---- 1) fix the direction: always from the LOWER end of the facade ----
      ;; lower Y first, and lower X as tie-break when the facade is horizontal.
      (if (or (< (cadr d2) (cadr d1))
              (and (< (abs (- (cadr d2) (cadr d1))) 1.0e-9)
                   (< (car d2) (car d1))))
        (setq tmp d1 d1 d2 d2 tmp)
      )

      (setq dx (- (car d2) (car d1)))
      (setq dy (- (cadr d2) (cadr d1)))
      (setq dd (sqrt (+ (* dx dx) (* dy dy))))

      (if (> dd 1.0e-9)
        (progn
          (setq ux (/ dx dd))
          (setq uy (/ dy dd))

          ;; ---- 2) one point inside the building decides which side is OUT ----
          (setq pin (getpoint "\nPick a point INSIDE the building: "))
          (if pin (setq pin (trans pin 1 0)))

          (if pin
            (progn
              (setq sx (- (car pin) (car d1)))
              (setq sy (- (cadr pin) (cadr d1)))
              ;; signed distance of the inside point from the line, on the
              ;; right-hand normal (uy,-ux) which was v3's "Out".
              (setq sgn (- (* uy sx) (* ux sy)))
              (cond
                ((> sgn 1.0e-9)
                 (setq outx (- uy) outy ux inTxt "RIGHT" outTxt "LEFT"))
                ((< sgn -1.0e-9)
                 (setq outx uy outy (- ux) inTxt "LEFT" outTxt "RIGHT"))
                (T
                 (princ "\nThat point is on the facade line - Out kept on the RIGHT side.")
                 (setq outx uy outy (- ux) inTxt "RIGHT" outTxt "LEFT"))
              )
              (princ (strcat "\nInside point is on the " inTxt " side of P1->P2."))
              (princ (strcat "\nSo OUT = " outTxt " side,  IN = " inTxt " side."
                             "   (fixed: same whichever end you pick first)"))
            )
            (progn
              (setq outx uy outy (- ux))
              (princ "\nNo inside point given - Out kept on the RIGHT side (old v3 side).")
            )
          )

          ;; ---- 3) shift: unchanged from v3 ----
          (initget "Out In Right Left")
          (setq kw (getkword "\nDirection [Out/In/Right/Left] <Out>: "))
          (if (null kw) (setq kw "Out"))

          (setq am (getreal "\nShift amount in mm <5>: "))
          (if (null am) (setq am 5.0))
          (setq v (* am 0.001))

          (cond
            ((= kw "Out")   (setq al 0.0 ac v))
            ((= kw "In")    (setq al 0.0 ac (- v)))
            ((= kw "Right") (setq al v ac 0.0))
            ((= kw "Left")  (setq al (- v) ac 0.0))
          )

          (setq out (strcat "\n=== " kw "  " (rtos am 2 2) " mm ===") n 0)

          (while (setq p (getpoint "\nPick point to adjust (Enter to finish): "))
            (setq q (trans p 1 0))
            (setq nx (+ (car q) (* al ux) (* ac outx)))
            (setq ny (+ (cadr q) (* al uy) (* ac outy)))
            (setq n (1+ n))
            (setq out
              (strcat out
                "\n\n[" (itoa n) "]"
                "\nOld:  X= " (rtos (car q) 2 4) "   Y= " (rtos (cadr q) 2 4)
                "\nNew:  X= " (rtos nx 2 4) "   Y= " (rtos ny 2 4)
              )
            )
            (princ (strcat "\n[" (itoa n) "] Old: X= " (rtos (car q) 2 4)
                           "  Y= " (rtos (cadr q) 2 4)
                           "   New: X= " (rtos nx 2 4)
                           "  Y= " (rtos ny 2 4)))
          )

          (if (= n 0)
            (princ "\nNo points picked.")
            (alert out)
          )
        )
        (princ "\nThe two points are the same - pick them further apart.")
      )
    )
    (princ "\nCancelled.")
  )
  (princ)
)
(princ "\nDSOKY SHIFT v4 loaded - type SHIFT")
(princ)

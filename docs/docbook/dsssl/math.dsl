;; math.dsl -- equations, and MathML set with the engine's flow objects
;; for mathematics.

;; ---------------------------------------------------------------- equations

;; An equation on a line of its own, in the middle; with a number at its
;; end where it has a title or equations are numbered. The line is the
;; equation's paragraph and holds what stands in a line -- the formula and
;; the number. A caption is paragraphs of its own and is set under that
;; line, not in it: in it they were set in the middle as the formula is,
;; and the number stood behind them on a line by itself.
(define (displayed-equation number)
  (let ((nd (current-node)))
    (make display-group
      space-before: %block-sep%
      space-after: %block-sep%
      (object-rule nd #t)
      (process-node-list (children-in nd '("title" "titleabbrev" "info")))
      (sosofo-append
      (if (node-list-empty? (children-in nd '("mediaobject")))
          (make paragraph
            quadding: 'center
            (process-node-list (children-except nd '("title" "titleabbrev" "info" "alt" "caption")))
            (if number
                (literal "\U-2003;\U-2003;(" number ")")
                (empty-sosofo)))
          (process-node-list (children-except nd '("title" "titleabbrev" "info" "alt" "caption"))))
      (process-node-list (children-in nd '("caption")))
      (object-rule nd #f)))))

(element equation (displayed-equation (label-of (current-node))))
(element informalequation (displayed-equation #f))
(element inlineequation (make sequence (process-children)))

(element mathphrase
  (make sequence
    font-posture: 'italic
    (process-children)))

;; ------------------------------------------------------------------ MathML

;; The text of a token, without the white space around it.
(define (token-text nd) (string-trim (data nd)))

;; A token: its characters, each with the class the engine spaces it by.
(define (math-token text slanted? class)
  (make sequence
    font-family-name: %math-font-family%
    font-posture: (if slanted? 'italic 'upright)
    font-weight: 'medium
    (let loop ((cs (string->list text)) (out (empty-sosofo)))
      (if (null? cs)
          out
          (loop (cdr cs)
                (sosofo-append out
                  (make character char: (car cs) math-class: class)))))))

;; Where an operator stands in its row, and the class that follows from it.
(define (operator-class nd)
  (let ((op (token-text nd))
        (first? (node-list-empty? (previous-element nd)))
        (last? (node-list-empty? (next-element nd))))
    (cond ((equal? (attr "lspace" nd) "0") 'ordinary)
          ((member op '("(" "[" "{")) 'opening)
          ((member op '(")" "]" "}")) 'closing)
          ((member op '("," ";")) 'punctuation)
          ((member op '("=" "<" ">" "\U-2264;" "\U-2265;" "\U-2260;" "\U-2248;" "\U-2190;" "\U-2192;" "\U-2208;")) 'relation)
          ((member op '("+" "\U-2212;" "-" "\U-00B7;" "\U-00D7;" "\U-00B1;"))
           (if (and first? (not last?)) 'ordinary 'binary))
          (else 'ordinary))))

(define (math-child k)
  (let ((kids (element-children (current-node))))
    (if (< k (node-list-length kids))
        (process-node-list (node-list-ref kids k))
        (empty-sosofo))))

(element mml:math
  (make math-sequence
    font-family-name: %math-font-family%
    (process-children)))

;; A row; one in parentheses is a fence, so that they grow with it.
(element mml:mrow
  (let* ((kids (element-children (current-node)))
         (n (node-list-length kids))
         (first (if (> n 1) (node-list-first kids) (empty-node-list)))
         (last (if (> n 1) (node-list-ref kids (- n 1)) (empty-node-list))))
    (if (and (equal? (gi first) "mml:mo") (equal? (token-text first) "(")
             (equal? (gi last) "mml:mo") (equal? (token-text last) ")"))
        (make fence
          (make sequence label: 'open (math-token "(" #f 'opening))
          (make sequence label: 'close (math-token ")" #f 'closing))
          (process-node-list (node-list-rest (node-list-head kids (- n 1)))))
        (make math-sequence (process-children)))))

(element mml:mi
  (let ((text (token-text (current-node))))
    (math-token text (= (string-length text) 1) 'ordinary)))

(element mml:mn (math-token (token-text (current-node)) #f 'ordinary))
(element mml:mo (math-token (token-text (current-node)) #f (operator-class (current-node))))
(element mml:mtext (make unmath (process-children)))

;; A space: so many quads where it says a width in em, else a thin one.
(element mml:mspace
  (let* ((said (attr "width"))
         (ems (if (and said (ends-with? said "em"))
                  (number-of (substring said 0 (- (string-length said) 2)) #f)
                  #f)))
    (if (and ems (>= ems 1))
        (let loop ((k ems) (out (empty-sosofo)))
          (if (< k 1)
              out
              (loop (- k 1)
                    (sosofo-append out (make character char: #\U-2003 math-class: 'space)))))
        (make character char: #\U-2009 math-class: 'space))))

(element mml:mfrac
  (make fraction
    (make math-sequence label: 'numerator (math-child 0))
    (make math-sequence label: 'denominator (math-child 1))))

(element mml:msup
  (make script
    (math-child 0)
    (make math-sequence label: 'post-sup (math-child 1))))

(element mml:msub
  (make script
    (math-child 0)
    (make math-sequence label: 'post-sub (math-child 1))))

(element mml:msubsup
  (make script
    (math-child 0)
    (make math-sequence label: 'post-sub (math-child 1))
    (make math-sequence label: 'post-sup (math-child 2))))

(element mml:msqrt (make radical (process-children)))

;; A root of another degree. The engine's backend for pages sets no degree
;; into the hook of the sign yet (what is given to that port is not
;; drawn), so the degree stands before the sign, raised.
(element mml:mroot
  (make math-sequence
    (make script
      (make math-sequence (empty-sosofo))
      (make math-sequence label: 'post-sup (math-child 1)))
    (make radical (math-child 0))))

;; What stands over a sign, under it, or both: its limits.
(element mml:mover
  (make math-operator
    (make math-sequence label: 'operator (math-child 0))
    (make math-sequence label: 'upper-limit (math-child 1))))

(element mml:munder
  (make math-operator
    (make math-sequence label: 'operator (math-child 0))
    (make math-sequence label: 'lower-limit (math-child 1))))

(element mml:munderover
  (make math-operator
    (make math-sequence label: 'operator (math-child 0))
    (make math-sequence label: 'lower-limit (math-child 1))
    (make math-sequence label: 'upper-limit (math-child 2))))

;; Groups that only say how what is in them is set: what is in them.
(element mml:mstyle (make math-sequence (process-children)))
(element mml:mpadded (make math-sequence (process-children)))

;; What takes room and is not seen: not set.
(element mml:mphantom (empty-sosofo))

;; A table of formulas: a grid, a cell for each.
(element mml:mtable
  (let* ((rows (child-elements (current-node) "mml:mtr"))
         (columns (let loop ((nl rows) (most 1))
                    (if (node-list-empty? nl)
                        most
                        (loop (node-list-rest nl)
                              (let ((n (node-list-length (element-children (node-list-first nl)))))
                                (if (> n most) n most)))))))
    (make grid
      grid-n-columns: columns
      (process-children))))

(element mml:mtr (process-children))

(element mml:mtd
  (make grid-cell
    (make math-sequence (process-children))))

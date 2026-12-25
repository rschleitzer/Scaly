;; lists.dsl -- lists of every kind, procedures, questions and answers,
;; glossaries.
;;
;; An item is a group that stands in from the list; its mark -- a bullet,
;; a number, "Q:" -- is made by the item's first paragraph, in that
;; paragraph's own rule (blocks.dsl), and hangs out to the left of it. An
;; item that does not begin with a paragraph has its mark on a line of its
;; own.

;; ------------------------------------------------------------ the mark

;; What begins with a mark.
(define %marked-items% '("listitem" "step" "callout" "question" "answer" "footnote"))

;; Is this paragraph the first thing in an item that has a mark?
(define (begins-item? nd)
  (let ((up (parent nd)))
    (and (member (gi up) %marked-items%)
         (marked? up)
         (node-list=? nd (first-block up)))))

;; The first child of an item that is set: not its title, not its info.
(define (first-block item)
  (let loop ((nl (children item)))
    (cond ((node-list-empty? nl) (empty-node-list))
          ((and (gi (node-list-first nl))
                (not (member (gi (node-list-first nl)) '("title" "titleabbrev" "info" "label"))))
           (node-list-first nl))
          (else (loop (node-list-rest nl))))))

;; An item of a list of terms has none; a footnote has one among the notes.
(define (marked? item)
  (cond ((equal? (gi item) "listitem")
         (named? (parent item) '("itemizedlist" "orderedlist")))
        (else #t)))

;; How far the text of an item stands in from its mark: wider where the
;; numbers of a list have two digits or come with those of the list above.
(define (item-step item)
  (let ((g (gi item)))
    (cond ((equal? g "listitem")
           (let ((list (parent item)))
             (if (equal? (gi list) "orderedlist")
                 (cond ((equal? (attr "inheritnum" list) "inherit")
                        (* %list-indent% (+ 1 (* 0.6 (depth-in item '("orderedlist"))))))
                       ((> (+ (list-start list) (node-list-length (child-elements list "listitem"))) 10)
                        (* %list-indent% 1.35))
                       (else %list-indent%))
                 %list-indent%)))
          ((member g '("question" "answer")) (* %list-indent% 1.35))
          (else %list-indent%))))

;; The mark of an item, as text.
(define (item-mark-text item)
  (let ((g (gi item)))
    (cond ((equal? g "listitem")
           (if (equal? (gi (parent item)) "orderedlist")
               (string-append (item-label item) ".")
               (bullet item)))
          ((equal? g "step") (string-append (step-label item) "."))
          ((equal? g "callout") (string-append "(" (number->string (child-number item)) ")"))
          ((member g '("question" "answer")) (qanda-label item))
          ((equal? g "footnote") (string-append (footnote-number item) "."))
          (else ""))))

(define (item-mark item)
  (make line-field
    field-width: (item-step item)
    field-align: 'start
    font-weight: (if (named? item '("question")) 'bold 'medium)
    font-posture: 'upright
    (let ((own (if (named? item '("question" "answer")) (first-child item "label") (empty-node-list))))
      (if (node-list-empty? own)
          (if (and (equal? (gi item) "callout") (attr-text "arearefs" item))
              (callout-marks item)
              (literal (item-mark-text item)))
          (with-mode #f (process-node-list own))))))

;; The first paragraph of an item: the mark, hanging, and the text.
(define (item-paragraph item content)
  (make paragraph
    space-before: (item-sep item)
    space-after: (item-sep item)
    first-line-start-indent: (- (item-step item))
    (item-mark item)
    content))

;; The mark on a line of its own, for an item that begins with something
;; else than a paragraph.
(define (item-mark-alone item)
  (if (and (marked? item)
           (not (named? (first-block item) '("para" "simpara"))))
      (with-mode mark-alone (process-node-list item))
      (empty-sosofo)))

;; (A line the stylesheet writes: in a mode, see lib.dsl.)
(mode mark-alone
  (default
    (let ((item (current-node)))
      (make paragraph
        space-before: (item-sep item)
        first-line-start-indent: (- (item-step item))
        keep-with-next?: #t
        (item-mark item)))))

;; What the paragraphs of an item are apart: half as much in a list that is
;; to be compact.
(define (item-sep item)
  (if (equal? (attr "spacing" (parent item)) "compact")
      0pt
      (/ %para-sep% 2)))

(define (item)
  (let ((nd (current-node)))
    (make display-group
      start-indent: (+ (inherited-start-indent) (item-step nd))
      (item-mark-alone nd)
      (process-node-list (children-except nd '("label"))))))

;; ------------------------------------------------------- lists with marks

(element itemizedlist (list-group))
(element orderedlist (list-group))

(define (list-group)
  (in-language
    (make display-group
      space-before: %para-sep%
      space-after: %para-sep%
      (process-children))))

(element listitem
  (if (marked? (current-node))
      (item)
      (make display-group
        start-indent: (if (and (equal? (gi (parent (current-node))) "varlistentry")
                               (terms-as-table? (parent (parent (current-node)))))
                          (inherited-start-indent)
                          (+ (inherited-start-indent) %term-indent%))
        (process-children))))

;; ------------------------------------------------------------- terms

;; A list of terms: each term over what it means -- or, where the
;; parameters say so, a table, the terms in its first column.
(define (terms-as-table? nd)
  (or %always-format-variablelist-as-table%
      (and %may-format-variablelist-as-table% (attr-text "termlength" nd) #t)))

;; How wide the column of the terms is: what the list says (a number of
;; characters, or a length), else %default-variablelist-termlength%
;; characters.
(define (term-width nd)
  (let* ((said (attr "termlength" nd))
         (count (number-of said #f))
         (measure (length-of said)))
    (cond (count (* count 0.55 %bf-size%))
          (measure measure)
          (else (* %default-variablelist-termlength% 0.55 %bf-size%)))))

(element variablelist
  (let ((nd (current-node)))
    (if (terms-as-table? nd)
        (make display-group
          space-before: %para-sep%
          space-after: %para-sep%
          (process-node-list (children-except nd '("varlistentry")))
          (make table
            (make table-column column-number: 1 width: (term-width nd))
            (make table-column column-number: 2 width: (table-unit 1))
            (process-node-list (children-in nd '("varlistentry")))))
        (list-group))))

(element varlistentry
  (let ((nd (current-node)))
    (if (terms-as-table? (parent nd))
        (make table-row
          (make table-cell
            cell-before-column-margin: 0pt
            cell-after-column-margin: 1em
            start-indent: 0pt
            (process-node-list (children-in nd '("term"))))
          (make table-cell
            cell-before-column-margin: 0pt
            cell-after-column-margin: 0pt
            start-indent: 0pt
            (process-node-list (children-except nd '("term")))))
        (make display-group
          space-before: (/ %para-sep% 2)
          (process-children)))))

;; A term is a paragraph of its own, kept with what it is the term of.
(element term
  (make paragraph
    keep-with-next?: #t
    space-before: (/ %para-sep% 2)
    space-after: 0pt
    font-weight: 'bold
    (process-children)))

;; ------------------------------------------------------------ plain lists

;; A list of short things: in the line (inline), else in columns.
(element simplelist
  (let* ((nd (current-node))
         (type (attr "type"))
         (members (child-elements nd "member"))
         (count (node-list-length members))
         (columns (let ((said (number-of (attr "columns") 1)))
                    (if (and (integer? said) (> said 0)) said 1))))
    (cond ((equal? type "inline")
           (make sequence (process-children)))
          ((or (= count 0) (set-in-line? nd))
           (make sequence (process-children)))
          (else
           (let ((rows (quotient (+ count (- columns 1)) columns)))
             (make table
               space-before: %para-sep%
               space-after: %para-sep%
               (let column ((c 1) (out (empty-sosofo)))
                 (if (> c columns)
                     out
                     (column (+ c 1)
                             (sosofo-append out
                               (make table-column
                                 column-number: c
                                 width: (if %simplelist-column-width%
                                            %simplelist-column-width%
                                            (table-unit 1)))))))
               (let loop ((r 0) (out (empty-sosofo)))
                 (if (= r rows)
                     out
                     (loop (+ r 1)
                           (sosofo-append out
                             (make table-row
                               (let cell ((c 0) (cells (empty-sosofo)))
                                 (if (= c columns)
                                     cells
                                     (cell (+ c 1)
                                           (let ((k (if (equal? type "horiz")
                                                        (+ (* r columns) c)
                                                        (+ (* c rows) r))))
                                             (sosofo-append cells
                                               (if (< k count)
                                                   (process-node-list (node-list-ref members k))
                                                   (make table-cell (empty-sosofo)))))))))))))))))))

(element member
  (let* ((list (parent (current-node)))
         (type (attr "type" list)))
    (if (or (equal? type "inline") (set-in-line? list))
        (make sequence
          (process-children)
          (literal (if (node-list-empty? (next-element (current-node))) "" ", ")))
        (make table-cell
          cell-before-column-margin: 0pt
          cell-after-column-margin: 1em
          (make paragraph (process-children))))))

;; A list in segments: each segment a line, the title of its column
;; before it.
(element segmentedlist (list-group))
(element segtitle (empty-sosofo))
(element seglistitem
  (make display-group
    space-before: (/ %para-sep% 2)
    (process-children)))
(element seg
  (let* ((nd (current-node))
         (titles (child-elements (parent (parent nd)) "segtitle"))
         (k (- (child-number nd) 1)))
    (make paragraph
      (if (< k (node-list-length titles))
          (make sequence
            font-weight: 'bold
            (with-mode again (process-node-list (node-list-ref titles k)))
            (literal ": "))
          (empty-sosofo))
      (process-children))))

(mode again
  (element segtitle (process-children)))

;; --------------------------------------------------------------- callouts

(element calloutlist (list-group))
(element callout (item))

;; ------------------------------------------------------------- procedures

(element procedure
  (make display-group
    space-before: %block-sep%
    space-after: %block-sep%
    (process-children)))
(element substeps (make display-group (process-children)))
(element stepalternatives (make display-group (process-children)))
(element step (item))

;; --------------------------------------------------- questions and answers

(element qandaset (list-group))
(element qandaentry
  (make display-group
    space-before: %para-sep%
    (process-children)))
(element question (item))
(element answer (item))
;; The label a question or an answer gives itself is its mark: it is set
;; there, by the paragraph the item begins with, and is the document's
;; text where it is.
(element label (make sequence (process-children)))

;; ---------------------------------------------------------------- glossary

(element glosslist (list-group))

(element glossentry
  (make display-group
    space-before: %para-sep%
    (process-children)))

;; A term of a glossary: a bold line in its entry, a piece of text in a
;; sentence.
(element glossterm
  (if (equal? (gi (parent (current-node))) "glossentry")
      (make paragraph
        font-weight: 'bold
        keep-with-next?: #t
        space-after: 0pt
        (process-children))
      (linked
        (make sequence
          font-posture: 'italic
          (process-children)))))

(element glossdef
  (make display-group
    start-indent: (+ (inherited-start-indent) %term-indent%)
    (process-children)))

(element glosssee
  (make paragraph
    start-indent: (+ (inherited-start-indent) %term-indent%)
    (make sequence font-posture: 'italic (literal (gentext "see") " "))
    (reference-or-content "otherterm")))

(element glossseealso
  (make paragraph
    start-indent: (+ (inherited-start-indent) %term-indent%)
    (make sequence font-posture: 'italic (literal (gentext "seealso") " "))
    (reference-or-content "otherterm")))

(element (glossentry acronym) (make paragraph (process-children)))
(element (glossentry abbrev) (make paragraph (process-children)))

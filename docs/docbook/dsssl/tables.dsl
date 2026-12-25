;; tables.dsl -- tables, CALS and HTML.
;;
;; A table is made by its group of columns (tgroup), a row by its row, a
;; cell by its entry: each element by its own rule, so that a new row and
;; a cell that is still empty are there on the page. A cell that holds
;; text is a paragraph; one that holds paragraphs and lists holds those.

(define %table-border%
  (make table-border line-thickness: %table-rule-thickness%))

;; ------------------------------------------------- the table and its title

(element table
  (if (html-table? (current-node))
      (html-table)
      (formal %table-title-after%)))

(element informaltable
  (if (html-table? (current-node))
      (html-table)
      (informal)))

;; What a table says in a line of its own: a caption of an HTML table, of a
;; figure, of a picture.
(element caption
  (if (text-only? (current-node))
      (make paragraph
        font-posture: 'italic
        space-before: %para-sep%
        space-after: %para-sep%
        (process-children))
      (make display-group
        font-posture: 'italic
        (process-children))))

;; -------------------------------------------------------------- CALS

(define (frame-side? frame side)
  (cond ((equal? frame "all") #t)
        ((equal? frame "border") #t)
        ((equal? frame "box") #t)
        ((equal? frame "sides") (member side '(left right)))
        ((equal? frame "top") (equal? side 'top))
        ((equal? frame "above") (equal? side 'top))
        ((equal? frame "bottom") (equal? side 'bottom))
        ((equal? frame "below") (equal? side 'bottom))
        ((equal? frame "topbot") (member side '(top bottom)))
        ((equal? frame "hsides") (member side '(top bottom)))
        ((equal? frame "vsides") (member side '(left right)))
        ((equal? frame "lhs") (equal? side 'left))
        ((equal? frame "rhs") (equal? side 'right))
        (else #f)))

(define (border-if yes)
  (if yes %table-border% #f))

;; The width of a column: "2*" a share of what is left, "3cm" a length.
(define (column-width said)
  (let ((text (if said (string-trim said) "")))
    (cond ((= (string-length text) 0) (table-unit 1))
          ((ends-with? text "*")
           (let ((share (number-of (substring text 0 (- (string-length text) 1)) 1)))
             (table-unit (if (> share 0) share 1))))
          ((length-of text) (length-of text))
          (else (table-unit 1)))))

(define (table-columns tgroup)
  (let ((count (columns-of tgroup)))
    (let loop ((k 1) (out (empty-sosofo)))
      (if (> k count)
          out
          (loop (+ k 1)
                (sosofo-append out
                  (let ((spec (colspec-numbered tgroup k)))
                    (make table-column
                      column-number: k
                      width: (column-width (if (node-list-empty? spec)
                                               #f
                                               (attr "colwidth" spec)))))))))))

(element tgroup
  (let* ((nd (current-node))
         (frame (frame-of nd)))
    (make table
      space-before: %para-sep%
      space-after: %para-sep%
      before-row-border: (border-if (frame-side? frame 'top))
      after-row-border: (border-if (frame-side? frame 'bottom))
      before-column-border: (border-if (frame-side? frame 'left))
      after-column-border: (border-if (frame-side? frame 'right))
      (make table-part
        (table-columns nd)
        (process-children)))))

(element colspec (empty-sosofo))
(element spanspec (empty-sosofo))

;; The head of a table is set again on every page the table goes on to.
(element thead
  (make sequence
    label: 'header
    (process-children)))

(element tfoot
  (make sequence
    label: 'footer
    (process-children)))

(element tbody (process-children))

(element row
  (make table-row
    min-row-height: (leading (inherited-font-size))
    (process-children)))

(define (line-wanted? name entry frame)
  (let ((said (cell-says name entry)))
    (cond ((equal? said "0") #f)
          ((equal? said "1") #t)
          (else (if (member frame '("none")) #f #t)))))

(define (cell-quadding said)
  (cond ((equal? said "center") 'center)
        ((equal? said "right") 'end)
        ((equal? said "justify") 'justify)
        (else 'start)))

(define (cell-row-align said)
  (cond ((equal? said "middle") 'center)
        ((equal? said "bottom") 'end)
        (else 'start)))

;; (`top-line?`: a cell of the first row of a head has the line of the
;; table's frame over it as its own, so that the head has it also where
;; the table goes on, on the next page -- the frame of the table is drawn
;; where the table begins and where it ends, not at the head set again.)
(define (cell head? column span rows quadding row-align col-line? row-line? top-line? content)
  (if column
      (make table-cell
        column-number: column
        n-columns-spanned: span
        n-rows-spanned: rows
        cell-row-alignment: row-align
        cell-before-row-border: (border-if top-line?)
        cell-after-column-border: (border-if col-line?)
        cell-after-row-border: (border-if row-line?)
        cell-before-row-margin: %table-cell-margin%
        cell-after-row-margin: %table-cell-margin%
        cell-before-column-margin: %table-cell-margin%
        cell-after-column-margin: %table-cell-margin%
        start-indent: 0pt
        end-indent: 0pt
        first-line-start-indent: 0pt
        quadding: quadding
        font-weight: (if head? 'bold (inherited-font-weight))
        content)
      (make table-cell
        n-columns-spanned: span
        n-rows-spanned: rows
        cell-row-alignment: row-align
        cell-before-row-border: (border-if top-line?)
        cell-after-column-border: (border-if col-line?)
        cell-after-row-border: (border-if row-line?)
        cell-before-row-margin: %table-cell-margin%
        cell-after-row-margin: %table-cell-margin%
        cell-before-column-margin: %table-cell-margin%
        cell-after-column-margin: %table-cell-margin%
        start-indent: 0pt
        end-indent: 0pt
        first-line-start-indent: 0pt
        quadding: quadding
        font-weight: (if head? 'bold (inherited-font-weight))
        content)))

;; What a cell holds: a paragraph of its text, or the blocks it holds.
(define (cell-content)
  (if (text-only? (current-node))
      (make paragraph
        space-before: 0pt
        space-after: 0pt
        (process-children))
      (process-children)))

(element entry
  (let* ((nd (current-node))
         (group (tgroup-of nd))
         (frame (if (node-list-empty? group) "all" (frame-of group))))
    (cell (inside? nd '("thead"))
          (cell-column nd)
          (cell-span nd)
          (+ 1 (number-of (attr "morerows") 0))
          (cell-quadding (cell-says "align" nd))
          (cell-row-align (cell-says "valign" nd))
          (line-wanted? "colsep" nd frame)
          (line-wanted? "rowsep" nd frame)
          (head-top? nd frame)
          (cell-content))))

;; Is this a cell of the first row of a head, of a table with a line over
;; it?
(define (head-top? entry frame)
  (let ((row (parent entry)))
    (and (equal? (gi (parent row)) "thead")
         (node-list-empty? (previous-element row))
         (frame-side? frame 'top)
         #t)))

;; A table in a cell.
(element entrytbl
  (let ((nd (current-node)))
    (make table-cell
      start-indent: 0pt
      end-indent: 0pt
      (make table
        (make table-part
          (table-columns nd)
          (process-children))))))

;; -------------------------------------------------------------- HTML

;; How many columns an HTML table has: as many as its first row has cells,
;; each as often as it spans.
(define (html-columns nd)
  (let ((row (node-list-first (select-elements (descendants nd) "tr"))))
    (if (node-list-empty? row)
        1
        (let loop ((cells (element-children row)) (n 0))
          (if (node-list-empty? cells)
              (if (> n 0) n 1)
              (loop (node-list-rest cells)
                    (+ n (let ((span (number-of (attr "colspan" (node-list-first cells)) 1)))
                           (if (and (integer? span) (> span 0)) span 1)))))))))

(define (html-table)
  (let* ((nd (current-node))
         (count (html-columns nd))
         (lined? (let ((border (attr "border")))
                   (not (or (not border) (equal? border "0") (equal? border ""))))))
    (make display-group
      space-before: %block-sep%
      space-after: %block-sep%
      (process-node-list (children-in nd '("title" "titleabbrev" "info" "caption")))
      (make table
        before-row-border: (border-if lined?)
        after-row-border: (border-if lined?)
        before-column-border: (border-if lined?)
        after-column-border: (border-if lined?)
        (make table-part
          (let loop ((k 1) (out (empty-sosofo)))
            (if (> k count)
                out
                (loop (+ k 1)
                      (sosofo-append out
                        (make table-column column-number: k width: (table-unit 1))))))
          (process-node-list (children-except nd '("title" "titleabbrev" "info" "caption"))))))))

(element col (empty-sosofo))
(element colgroup (empty-sosofo))

(element tr
  (make table-row
    min-row-height: (leading (inherited-font-size))
    (process-children)))

(define (html-cell head?)
  (let* ((nd (current-node))
         (table (ancestor-named nd '("table" "informaltable")))
         (border (if (node-list-empty? table) #f (attr "border" table)))
         (lined? (not (or (not border) (equal? border "0") (equal? border "")))))
    (cell (or head? (inside? nd '("thead")))
          #f
          (let ((span (number-of (attr "colspan") 1)))
            (if (and (integer? span) (> span 0)) span 1))
          (let ((span (number-of (attr "rowspan") 1)))
            (if (and (integer? span) (> span 0)) span 1))
          (cell-quadding (attr "align"))
          (cell-row-align (attr "valign"))
          lined?
          lined?
          (and lined?
               (equal? (gi (parent (parent nd))) "thead")
               (node-list-empty? (previous-element (parent nd))))
          (cell-content))))

(element td (html-cell #f))
(element th (html-cell #t))

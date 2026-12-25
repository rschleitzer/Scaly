;; html-tables.dsl -- tables in HTML.
;;
;; A CALS table becomes a table of HTML: each tgroup a table with its
;; columns (colgroup), its head, its body and its foot; the title is the
;; caption of the first. A table written in the HTML model is passed on
;; as it is. Either stands in a box of its own, which scrolls where the
;; table is wider than the page (the style sheet's doing), and its
;; footnotes stand under it.
;;
;; What a table says of its look is said again as classes and as the few
;; styles a document itself asks for: the width of a column, how a cell
;; is aligned. Lines are the style sheet's: frame, colsep and rowsep name
;; classes.

(element table (table))
(element informaltable (table))

;; Is this table one in the HTML model -- rows, and no tgroup?
(define (rows-of-html? nd)
  (and (html-table? nd)
       (not (node-list-empty? (children-in nd '("tr" "thead" "tbody" "tfoot" "col" "colgroup" "caption"))))))

;; Is there a table of HTML made of this table? Not of one that is a
;; picture.
(define (table-in-html? nd)
  (or (rows-of-html? nd)
      (not (node-list-empty? (child-elements nd "tgroup")))))

(define (table)
  (let ((nd (current-node)))
    (if (rows-of-html? nd)
        (html-table nd)
        (elb-classed "div" (if (title-after? nd) "title-after" #f)
          (line-end)
          ;; (the title is the caption of the first tgroup; a table
          ;; without one has it over itself)
          (if (table-in-html? nd)
              (empty-sosofo)
              (process-node-list (children-in nd '("title"))))
          (process-node-list (children-except nd '("title" "titleabbrev" "info")))
          (table-notes nd)))))

;; What a table says in a line of its own under itself, and what stands
;; under a picture.
(element caption
  (if (and (html-table? (parent (current-node)))
           (named? (parent (current-node)) %html-tables%))
      (elb "caption"
        (label-before (formal-prefix (parent (current-node))))
        (process-children))
      (elb "div" (process-children))))

;; ------------------------------------------------------------------- CALS

;; The classes of a tgroup's table: its frame, and the lines between its
;; columns and rows where the table says there are none.
(define (table-classes tgroup)
  (let ((table (parent tgroup)))
    (string-append
      "frame-" (frame-of tgroup)
      (if (equal? (cell-says "colsep" tgroup) "0") " no-colsep" "")
      (if (equal? (cell-says "rowsep" tgroup) "0") " no-rowsep" "")
      (if (equal? (attr "pgwide" table) "1") " wide" ""))))

;; The widths the columns of a tgroup say: "2*" a share of what the
;; table is wide, "3cm" a length. #f for a column that says none.
(define (star-of said)
  (let ((text (if said (string-trim said) "")))
    (if (ends-with? text "*")
        (let ((share (number-of (substring text 0 (- (string-length text) 1)) 1)))
          (if (> share 0) share 1))
        #f)))

(define (column-style tgroup k stars)
  (let* ((spec (colspec-numbered tgroup k))
         (said (if (node-list-empty? spec) #f (attr-text "colwidth" spec)))
         (star (star-of said)))
    (cond ((not said) #f)
          (star (if (> stars 0)
                    (string-append "width: " (number->string (round (/ (* 100 star) stars))) "%")
                    #f))
          ((css-length said) (string-append "width: " (css-length said)))
          (else #f))))

;; The sum of the shares of the columns that say one; 0 where a column
;; says a length, or none says anything: the browser divides then.
(define (stars-of tgroup count)
  (let loop ((k 1) (sum 0))
    (if (> k count)
        sum
        (let* ((spec (colspec-numbered tgroup k))
               (said (if (node-list-empty? spec) #f (attr-text "colwidth" spec)))
               (star (star-of said)))
          (cond (star (loop (+ k 1) (+ sum star)))
                ((not said) (loop (+ k 1) (+ sum 1)))
                (else 0))))))

(define (table-columns tgroup)
  (let* ((count (columns-of tgroup))
         (stars (if (node-list-empty? (child-elements tgroup "colspec")) 0 (stars-of tgroup count))))
    (if (node-list-empty? (child-elements tgroup "colspec"))
        (empty-sosofo)
        (hb "colgroup" '()
          (let loop ((k 1) (out (empty-sosofo)))
            (if (> k count)
                out
                (loop (+ k 1)
                      (sosofo-append out
                        (void "col" (list (list "style" (column-style tgroup k stars))))))))))))

(element tgroup
  (let* ((nd (current-node))
         (table (parent nd))
         (first? (node-list-empty? (select-elements (preced nd) "tgroup"))))
    (hb "div" '(("class" "table-box"))
      (hb "table" (list (list "class" (table-classes nd)))
        (line-end)
        (if first?
            (process-node-list (children-in table '("title")))
            (empty-sosofo))
        (table-columns nd)
        (process-node-list (children-in nd '("thead")))
        (process-node-list (children-in nd '("tbody")))
        (process-node-list (children-in nd '("tfoot")))))))

(element colspec (empty-sosofo))
(element spanspec (empty-sosofo))
(element thead (elb "thead" (line-end) (process-children)))
(element tbody (elb "tbody" (line-end) (process-children)))
(element tfoot (elb "tfoot" (line-end) (process-children)))

(element row
  (elb-with "tr" (list (list "style" (vertical-style (attr "valign"))))
    (process-children)))

(define (horizontal-style said)
  (cond ((equal? said "center") "text-align: center")
        ((equal? said "right") "text-align: right")
        ((equal? said "left") "text-align: left")
        ((equal? said "justify") "text-align: justify")
        (else #f)))

(define (vertical-style said)
  (cond ((equal? said "middle") "vertical-align: middle")
        ((equal? said "bottom") "vertical-align: bottom")
        ((equal? said "top") "vertical-align: top")
        (else #f)))

;; Two styles as one attribute; #f where neither says anything.
(define (styles a b)
  (cond ((and a b) (string-append a "; " b))
        (a a)
        (b b)
        (else #f)))

(define (span-of n)
  (if (> n 1) (number->string n) #f))

;; A cell: of the head a th, else a td; over the columns its names say
;; (namest, nameend) and the rows it says (morerows), aligned as it, its
;; column or its table says.
(element entry
  (let* ((nd (current-node))
         (head? (inside? nd '("thead"))))
    (elb-more (if head? "th" "td")
      (cell-lines nd)
      (list (list "colspan" (span-of (cell-span nd)))
            (list "rowspan" (span-of (+ 1 (count-of (attr "morerows") 0))))
            (list "scope" (if head? "col" #f))
            (list "style" (styles (horizontal-style (cell-align nd))
                                  (vertical-style (attr "valign")))))
      (process-children))))

;; The lines of a cell where it, its column or its row says otherwise
;; than its table (colsep, rowsep): a class for the line at its right and
;; one for the line under it, #f where nothing is said.
(define (cell-lines entry)
  (let* ((group (tgroup-of entry))
         (name (let ((from (attr "nameend" entry)))
                 (if from from (attr "colname" entry))))
         (spec (if (and name (not (node-list-empty? group)))
                   (colspec-named group name)
                   (empty-node-list)))
         (said (lambda (attribute row?)
                 (cond ((attr attribute entry) (attr attribute entry))
                       ((and row? (attr attribute (parent entry))) (attr attribute (parent entry)))
                       ((and (not (node-list-empty? spec)) (attr attribute spec)) (attr attribute spec))
                       (else #f))))
         (class-of (lambda (attribute value)
                     (cond ((equal? value "0") (string-append "no-" attribute))
                           ((equal? value "1") attribute)
                           (else #f))))
         (col (class-of "colsep" (said "colsep" #f)))
         (row (class-of "rowsep" (said "rowsep" #t))))
    (cond ((and col row) (string-append col " " row))
          (col col)
          (else row))))

;; How a cell is aligned: what it says, else its column, else its
;; tgroup.
(define (cell-align entry)
  (let ((own (attr "align" entry)))
    (if own
        own
        (let* ((group (tgroup-of entry))
               (name (let ((from (attr "namest" entry)))
                       (if from from (attr "colname" entry))))
               (spec (if (and name (not (node-list-empty? group)))
                         (colspec-named group name)
                         (empty-node-list))))
          (cond ((and (not (node-list-empty? spec)) (attr "align" spec)) (attr "align" spec))
                ((not (node-list-empty? group)) (attr "align" group))
                (else #f))))))

;; A table in a cell.
(element entrytbl
  (let ((nd (current-node)))
    (elb-with "td" (list (list "colspan" (span-of (cell-span nd))))
      (hb "table" '(("class" "entrytbl"))
        (table-columns nd)
        (process-node-list (children-in nd '("thead")))
        (process-node-list (children-in nd '("tbody")))))))

;; ----------------------------------------------------- the HTML model

;; The attributes of the current node that HTML has under the same name.
(define (passed names)
  (map (lambda (name) (list name (attr-text name))) names))

;; A width a document says, as a style sheet says it: "50%", "3cm", and
;; a bare number as pixels. #f for what is none.
(define (css-length said)
  (let* ((text (if said (string-trim said) ""))
         (n (string-length text)))
    (cond ((= n 0) #f)
          ((string->number text) (string-append text "px"))
          ((and (> n 1) (equal? (string-ref text (- n 1)) #\%)
                (string->number (substring text 0 (- n 1))))
           text)
          ((and (> n 2)
                (member (substring text (- n 2) n) '("pt" "px" "em" "cm" "mm" "in" "pc" "ex" "ch" "vw"))
                (string->number (substring text 0 (- n 2))))
           text)
          ((and (> n 2) (equal? (substring text (- n 2) n) "pi")
                (string->number (substring text 0 (- n 2))))
           (string-append (substring text 0 (- n 2)) "pc"))
          (else #f))))

(define (width-style said)
  (let ((width (css-length said)))
    (if width (string-append "width: " width) #f)))

(define (html-table nd)
  (let ((border (attr-text "border" nd)))
    (elb-classed "div" "html-model"
      (line-end)
      (hb "div" '(("class" "table-box"))
        (hb "table" (list (list "class" (if (and border (not (equal? border "0"))) "frame-all" "frame-none"))
                          (list "style" (width-style (attr "width" nd))))
          (line-end)
          ;; (a caption is the first thing in a table of HTML: the title
          ;; of a table that has no caption is)
          (if (node-list-empty? (children-in nd '("caption")))
              (process-node-list (children-in nd '("title")))
              (process-node-list (children-in nd '("caption"))))
          (process-node-list (children-except nd '("title" "titleabbrev" "info" "caption")))))
      (table-notes nd))))

(element colgroup
  (elb-with "colgroup" (append (passed '("span")) (list (list "style" (width-style (attr "width")))))
    (process-children)))

(element col
  (void "col" (append (passed '("span")) (list (list "style" (width-style (attr "width")))))))

(element tr
  (elb-with "tr" (list (list "style" (styles (horizontal-style (attr "align"))
                                             (vertical-style (attr "valign")))))
    (process-children)))

(define (html-cell name)
  (elb-with name
    (append (passed '("colspan" "rowspan" "headers" "scope" "abbr"))
            (list (list "style" (styles (styles (horizontal-style (attr "align"))
                                                (vertical-style (attr "valign")))
                                        (width-style (attr "width"))))))
    (process-children)))

(element td (html-cell "td"))
(element th (html-cell "th"))

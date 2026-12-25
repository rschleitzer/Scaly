;; numbers.dsl -- what the stylesheets count beside labels: the number of
;; a footnote, of an item of a list, of a question, of an entry of a
;; bibliography, of the area of a callout, and the lines of a listing.
;;
;; Nothing is set here. The pages and the HTML pages say the same numbers
;; because both ask this file.

;; --------------------------------------------------------------- footnotes

;; The number of a footnote, or of a link that has one: among the
;; footnotes of its chapter (%footnote-number-restarts%) or of the
;; document.
(define (footnote-number nd)
  (number->string
    (if (links-noted?)
        (let* ((in (if %footnote-number-restarts% (numbered-in nd) (empty-node-list)))
               (scope (if (node-list-empty? in) (document-element nd) in)))
          (let loop ((nl (descendants scope)) (n 1))
            (cond ((node-list-empty? nl) n)
                  ((node-list=? (node-list-first nl) nd) n)
                  ((or (equal? (gi (node-list-first nl)) "footnote")
                       (noted-link? (node-list-first nl)))
                   (loop (node-list-rest nl) (+ n 1)))
                  (else (loop (node-list-rest nl) n)))))
        (if %footnote-number-restarts%
            (number-in-component nd)
            (element-number nd)))))

;; ------------------------------------------------------------------- lists

;; The bullet of an item: what its list says in mark, else by how deep the
;; list is.
(define (bullet item)
  (let* ((list (parent item))
         (said (let ((own (attr-text "override" item)))
                 (if own own (attr-text "mark" list))))
         (depth (depth-in item '("itemizedlist"))))
    (cond ((not said)
           (case (modulo depth 3)
             ((1) "\U-2022;")
             ((2) "\U-2013;")
             (else "\U-25E6;")))
          ((member said '("bullet" "disc")) "\U-2022;")
          ((member said '("dash" "endash")) "\U-2013;")
          ((member said '("box" "square")) "\U-25AA;")
          ((member said '("circle" "opencircle")) "\U-25E6;")
          ((equal? said "none") "")
          (else "\U-2022;"))))

;; Where the numbers of a list begin: at what it says, behind the list
;; before it where it goes on from that, at 1.
(define (list-start list)
  (let ((said (number-of (attr "startingnumber" list) #f)))
    (cond (said said)
          ((equal? (attr "continuation" list) "continues")
           (let ((before (let loop ((nl (node-list-reverse (preced list))))
                           (cond ((node-list-empty? nl) (empty-node-list))
                                 ((equal? (gi (node-list-first nl)) "orderedlist") (node-list-first nl))
                                 (else (loop (node-list-rest nl)))))))
             (if (node-list-empty? before)
                 1
                 (+ (list-start before)
                    (node-list-length (child-elements before "listitem"))))))
          (else 1))))

;; How a list counts: what it says, else 1, a, i, A, I by how deep it is.
(define (list-format list)
  (let ((said (attr "numeration" list)))
    (cond ((equal? said "arabic") "1")
          ((equal? said "loweralpha") "a")
          ((equal? said "lowerroman") "i")
          ((equal? said "upperalpha") "A")
          ((equal? said "upperroman") "I")
          (else (case (modulo (depth-in list '("orderedlist")) 5)
                  ((0) "1") ((1) "a") ((2) "i") ((3) "A") (else "I"))))))

;; The number of an item of a counted list, with those of the lists above
;; where the list says so.
(define (item-label item)
  (let* ((list (parent item))
         (own (format-number (+ (list-start list) (- (child-number item) 1))
                             (list-format list)))
         (above (ancestor-named list '("listitem"))))
    (if (and (equal? (attr "inheritnum" list) "inherit")
             (not (node-list-empty? above))
             (equal? (gi (parent above)) "orderedlist"))
        (string-append (item-label above) "." own)
        own)))

;; What stands before a question or an answer, by what the set says
;; (defaultlabel): "Q:" and "A:" (qanda, and where it says nothing), the
;; number of the question -- behind that of its section where
;; %qanda-inherit-numeration% -- and nothing before the answer (number),
;; or nothing at all (none).
(define (qanda-label item)
  (let* ((set (ancestor-named item '("qandaset")))
         (how (if (node-list-empty? set) #f (attr "defaultlabel" set)))
         (entry (parent item)))
    (cond ((equal? how "none") "")
          ((equal? how "number")
           (if (equal? (gi item) "question")
               (let ((section (ancestor-named item %sections%)))
                 (string-append
                   (if (and %qanda-inherit-numeration%
                            (not (node-list-empty? section))
                            (label-of section))
                       (string-append (label-of section) ".")
                       "")
                   (number->string (child-number entry))
                   "."))
               ""))
          (else (gentext (gi item) item)))))

;; ----------------------------------------------------------- bibliographies

;; The number of an entry among the entries of its bibliography.
(define (entry-number entry)
  (let ((all (let ((home (ancestor-named entry '("bibliography" "bibliolist"))))
               (if (node-list-empty? home)
                   (children (parent entry))
                   (descendants home)))))
    (let loop ((nl all) (n 1))
      (cond ((node-list-empty? nl) n)
            ((node-list=? (node-list-first nl) entry) n)
            ((member (gi (node-list-first nl)) '("biblioentry" "bibliomixed"))
             (loop (node-list-rest nl) (+ n 1)))
            (else (loop (node-list-rest nl) n))))))

(define (entry-number-prefix entry)
  (if biblio-number
      (string-append "[" (number->string (entry-number entry)) "] ")
      ""))

;; Is this entry set? Always -- or, with biblio-filter-used, where
;; something in the document refers to it: an element that names its ID,
;; or a citation that says its abbreviation.
(define (entry-wanted? entry)
  (or (not biblio-filter-used)
      (let ((id (attr-text "xml:id" entry))
            (abbrev (let ((own (first-child entry "abbrev")))
                      (if (node-list-empty? own) #f (string-trim (data own))))))
        (let loop ((nl (descendants (document-element entry))))
          (cond ((node-list-empty? nl) #f)
                ((let ((nd (node-list-first nl)))
                   (and (gi nd)
                        (or (and id (equal? (attribute-string "linkend" nd) id))
                            (and abbrev
                                 (equal? (gi nd) "citation")
                                 (equal? (string-trim (data nd)) abbrev)))))
                 #t)
                (else (loop (node-list-rest nl))))))))

;; ---------------------------------------------------------------- listings

;; How many lines this display has.
(define (line-count nd)
  (let* ((text (data nd))
         (n (string-length text)))
    (let loop ((i 0) (lines 1))
      (cond ((= i n) (if (and (> n 0) (equal? (string-ref text (- n 1)) #\U-000A)) (- lines 1) lines))
            (else (loop (+ i 1)
                        (if (equal? (string-ref text i) #\U-000A) (+ lines 1) lines)))))))

;; Are the lines of this display numbered? It says so itself
;; (linenumbering), or the parameter for its kind does.
(define (numbered? nd)
  (let ((said (attr "linenumbering" nd)))
    (cond ((equal? said "numbered") #t)
          ((equal? said "unnumbered") #f)
          (else (case (gi nd)
                  (("programlisting") %number-programlisting-lines%)
                  (("screen") %number-screen-lines%)
                  (("synopsis") %number-synopsis-lines%)
                  (("funcsynopsisinfo") %number-funcsynopsisinfo-lines%)
                  (("literallayout") %number-literallayout-lines%)
                  (("address") %number-address-lines%)
                  (else #f))))))

;; A number as wide as %linenumber-length%, filled up at its left.
(define (padded-number n)
  (let loop ((s (number->string n)))
    (if (< (string-length s) %linenumber-length%)
        (loop (string-append %linenumber-padchar% s))
        s)))

;; The areas marked in this listing: those of the areaspec beside it.
(define (areas-of nd)
  (if (named? (parent nd) '("programlistingco" "screenco"))
      (select-elements (descendants (first-child (parent nd) "areaspec")) "area")
      (empty-node-list)))

;; The number an area is marked with: its place in the areaspec, an area
;; of a set that of the set.
(define (area-number area)
  (let ((counted (if (equal? (gi (parent area)) "areaset") (parent area) area)))
    (let loop ((nd counted) (n 1))
      (let ((before (previous-element nd)))
        (if (node-list-empty? before) n (loop before (+ n 1)))))))

;; The line an area names: the first number of its coordinates.
(define (area-line area)
  (let* ((coords (string-trim (if (attr "coords" area) (attr "coords" area) "")))
         (end (let loop ((i 0))
                (cond ((= i (string-length coords)) i)
                      ((member (string-ref coords i) '(#\space #\, #\;)) i)
                      (else (loop (+ i 1)))))))
    (number-of (substring coords 0 end) 0)))

;; The mark of a callout: its number in parentheses, or in a filled
;; circle (%callout-fancy-bug%, for the numbers there are circles for).
(define (callout-bug n)
  (if (and %callout-fancy-bug% (> n 0) (< n 11))
      (string (list-ref '(#\U-2776 #\U-2777 #\U-2778 #\U-2779 #\U-277A
                          #\U-277B #\U-277C #\U-277D #\U-277E #\U-277F)
                        (- n 1)))
      (string-append "(" (number->string n) ")")))

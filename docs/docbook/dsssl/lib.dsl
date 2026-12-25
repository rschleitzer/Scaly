;; lib.dsl -- what the rules are written with: nodes, strings, sizes.

;; LINES THE STYLESHEET WRITES. A line the stylesheet writes by itself --
;; the word over a note, the heading of the contents, the mark of an item
;; that begins with a listing -- is made IN A MODE, with the element it
;; belongs to processed there. A paragraph made in an element's own rule
;; makes that element a paragraph of the page for whoever edits it, with
;; every paragraph it holds inside; made in a mode it is a line of the
;; page and nothing of the document's. So an element that holds
;; paragraphs makes none in its own rule, and each kind of written line
;; has a mode of one default rule (word, heading, mark-alone,
;; contents-heading, contents-line, titles-heading, titles-line) that
;; calls a procedure; defining that procedure again changes the line.

(define-unit em %bf-size%)

;; ------------------------------------------------------------------ nodes

;; An attribute of a node, #f where it has none.
(define (attr name #!optional (nd (current-node)))
  (attribute-string name nd))

;; The same, where an attribute with nothing in it is none.
(define (attr-text name #!optional (nd (current-node)))
  (let ((v (attribute-string name nd)))
    (if (and v (> (string-length v) 0)) v #f)))

;; Is the name of this node one of these?
(define (named? nd names)
  (if (member (gi nd) names) #t #f))

;; The children of a node that are elements.
(define (element-children nd)
  (let loop ((nl (children nd)) (out (empty-node-list)))
    (if (node-list-empty? nl)
        out
        (loop (node-list-rest nl)
              (if (gi (node-list-first nl))
                  (node-list out (node-list-first nl))
                  out)))))

;; The first child of a node that is an element; an empty list where none.
(define (first-element nd)
  (let loop ((nl (children nd)))
    (cond ((node-list-empty? nl) (empty-node-list))
          ((gi (node-list-first nl)) (node-list-first nl))
          (else (loop (node-list-rest nl))))))

;; The children of a node of one name.
(define (child-elements nd name)
  (select-elements (children nd) name))

(define (first-child nd name)
  (let ((nl (select-elements (children nd) name)))
    (if (node-list-empty? nl) nl (node-list-first nl))))

;; The element before this one among its siblings, and the one behind it;
;; an empty list where none.
(define (previous-element nd)
  (let loop ((nl (node-list-reverse (preced nd))))
    (cond ((node-list-empty? nl) (empty-node-list))
          ((gi (node-list-first nl)) (node-list-first nl))
          (else (loop (node-list-rest nl))))))

(define (next-element nd)
  (let loop ((nl (follow nd)))
    (cond ((node-list-empty? nl) (empty-node-list))
          ((gi (node-list-first nl)) (node-list-first nl))
          (else (loop (node-list-rest nl))))))

;; The nearest ancestor of a node whose name is one of these; an empty list
;; where none.
(define (ancestor-named nd names)
  (let loop ((p (parent nd)))
    (cond ((node-list-empty? p) (empty-node-list))
          ((member (gi p) names) p)
          (else (loop (parent p))))))

(define (inside? nd names)
  (not (node-list-empty? (ancestor-named nd names))))

;; How many ancestors of a node have one of these names.
(define (depth-in nd names)
  (let loop ((p (parent nd)) (n 0))
    (if (node-list-empty? p)
        n
        (loop (parent p) (if (member (gi p) names) (+ n 1) n)))))

;; The document element.
(define (document-element #!optional (nd (current-node)))
  (let loop ((n nd))
    (let ((p (parent n)))
      (if (or (node-list-empty? p) (not (gi p))) n (loop p)))))

;; Has this element nothing in it -- no element, and no text but white
;; space?
(define (blank-string? s)
  (let loop ((i 0))
    (cond ((= i (string-length s)) #t)
          ((member (string-ref s i) (list #\space #\U-0009 #\U-000A #\U-000D)) (loop (+ i 1)))
          (else #f))))

(define (empty-element? nd)
  (and (node-list-empty? (first-element nd))
       (blank-string? (data nd))))

;; The element an ID names; an empty list for no ID and for one nothing
;; has. (A reference to nothing is refused by the parser, and stands in a
;; document all the same between two steps of an editor.)
(define (target-of id)
  (if (and id (> (string-length id) 0))
      (element-with-id id)
      (empty-node-list)))

;; ---------------------------------------------------------------- strings

(define (string-trim s)
  (let* ((n (string-length s))
         (start (let loop ((i 0))
                  (if (and (< i n) (member (string-ref s i) (list #\space #\U-0009 #\U-000A #\U-000D)))
                      (loop (+ i 1))
                      i)))
         (end (let loop ((i n))
                (if (and (> i start) (member (string-ref s (- i 1)) (list #\space #\U-0009 #\U-000A #\U-000D)))
                    (loop (- i 1))
                    i))))
    (substring s start end)))

(define (starts-with? s prefix)
  (and (>= (string-length s) (string-length prefix))
       (equal? (substring s 0 (string-length prefix)) prefix)))

(define (ends-with? s suffix)
  (and (>= (string-length s) (string-length suffix))
       (equal? (substring s (- (string-length s) (string-length suffix)) (string-length s)) suffix)))

;; The number a string says, or what is given where it says none: an
;; attribute of a number is CDATA to a DTD, and anything may stand in it.
(define (number-of s otherwise)
  (let ((n (if (and s (> (string-length (string-trim s)) 0))
               (string->number (string-trim s))
               #f)))
    (if n n otherwise)))

;; The names in a string of names divided by white space (IDREFS): a
;; list of strings.
(define (split-names s)
  (if (not s)
      '()
      (let loop ((i 0) (from 0) (out '()))
        (cond ((= i (string-length s))
               (reverse (if (> i from) (cons (substring s from i) out) out)))
              ((member (string-ref s i) '(#\space #\U-0009 #\U-000A #\U-000D))
               (loop (+ i 1) (+ i 1) (if (> i from) (cons (substring s from i) out) out)))
              (else (loop (+ i 1) from out))))))

;; A template with one place: "Chapter %n" with "3" is "Chapter 3".
(define (fill-in template mark value)
  (let loop ((i 0))
    (cond ((> (+ i 2) (string-length template)) template)
          ((equal? (substring template i (+ i 2)) mark)
           (string-append (substring template 0 i)
                          value
                          (substring template (+ i 2) (string-length template))))
          (else (loop (+ i 1))))))

;; A length a document writes -- "3cm", "40pt", "2.5in", "12" (points) --,
;; or #f for anything else ("50%", "3*").
(define (length-of s)
  (if (and s (> (string-length (string-trim s)) 0))
      (let* ((t (string-trim s))
             (n (string-length t))
             (unit (if (> n 2) (substring t (- n 2) n) ""))
             (value (if (> n 2) (string->number (substring t 0 (- n 2))) #f))
             (bare (string->number t)))
        (cond (bare (* bare 1pt))
              ((not value) #f)
              ((equal? unit "pt") (* value 1pt))
              ((equal? unit "mm") (* value 1mm))
              ((equal? unit "cm") (* value 1cm))
              ((equal? unit "in") (* value 1in))
              ((equal? unit "pc") (* value 12pt))
              ((equal? unit "pi") (* value 12pt))
              ((equal? unit "px") (* value 0.75pt))
              ((equal? unit "em") (* value %bf-size%))
              (else #f)))
      #f))

;; ------------------------------------------------------------------ sizes

;; The size of a heading n steps above the text.
(define (HSIZE n)
  (* %bf-size% (expt %hsize-bump-factor% (if (< n 0) 0 n))))

(define (leading size)
  (* size %line-spacing-factor%))

;; ----------------------------------------------------------------- colour

(define (rgb r g b)
  (color (color-space "ISO/IEC 10179:1996//Color-Space Family::Device RGB") r g b))

(define %link-color%
  (if %link-color-rgb%
      (rgb (car %link-color-rgb%) (cadr %link-color-rgb%) (caddr %link-color-rgb%))
      #f))

(define %rule-color% (rgb 0.6 0.6 0.6))

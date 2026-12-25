;; contents.dsl -- the table of contents and the lists of titles.
;;
;; The contents are made of the document, a line for each part, each
;; component and each section down to %toc-section-depth%: its label, its
;; title shown again, and the page it begins on. Every line is a link to
;; what it names.

;; Every line here is one the stylesheet writes, and so each is made in a
;; mode with the element it names (see lib.dsl): no paragraph of the
;; contents is the book's own.

(define (contents-heading text)
  (component-heading (literal text)))

(define (contents nd)
  (make display-group
    (with-mode contents-heading (process-node-list nd))
    (make display-group
      font-weight: 'bold
      (contents-lines (children nd)))))

(mode contents-heading
  (default (contents-heading (gentext "contents" (current-node)))))

;; The lines for these nodes and, under each, further in, for what it
;; holds. How far in a line stands and how heavy it is it inherits: the
;; lines of what stands at the top are bold, as those of parts are.
(define (contents-lines nl)
  (let loop ((rest nl) (out (empty-sosofo)))
    (if (node-list-empty? rest)
        out
        (loop (node-list-rest rest)
              (let ((nd (node-list-first rest)))
                (if (contents-line? nd)
                    (sosofo-append out
                      (with-mode contents-line (process-node-list nd))
                      (make display-group
                        font-weight: 'medium
                        start-indent: (+ (inherited-start-indent) 1.5em)
                        (contents-lines (children nd))))
                    out))))))

(mode contents-line
  (default (contents-line (current-node))))

(define (contents-line nd)
  (let ((part? (named? nd '("part" "reference" "book"))))
    (make paragraph
      font-weight: (if part? 'bold (inherited-font-weight))
      space-before: (if (or part? (equal? (inherited-font-weight) 'bold)) %para-sep% 0pt)
      quadding: 'start
      keep-with-next?: part?
      (make link
        destination: (node-list-address nd)
        (literal (heading-prefix nd))
        (title-again nd)
        (make leader font-weight: 'medium (literal " ."))
        (before-page)
        (page-of nd)))))

;; What stands between the dots of a line and its page number: a space
;; no line is broken at. A title that fills its line had the number
;; alone at the left of the next one; so the number is never parted
;; from the dots, which take it to the right edge of whatever line it
;; stands in.
(define (before-page)
  (literal "\U-00A0;"))

;; The number of the page a node begins on.
(define (page-of nd)
  (with-mode page-of (process-node-list nd)))

(mode page-of
  (default (current-node-page-number-sosofo)))

;; ------------------------------------------------------- lists of titles

;; A list of the figures (tables, examples, equations) of a book, where one
;; is wanted and the book has any.
(define (lists-of-titles nd)
  (let loop ((names %generate-book-lot-list%) (out (empty-sosofo)))
    (if (null? names)
        out
        (loop (cdr names)
              (let ((those (select-elements (descendants nd) (car names))))
                (if (node-list-empty? those)
                    out
                    (sosofo-append out
                      (pages-for "i" (empty-sosofo)
                        (make display-group
                          (with-mode titles-heading (process-node-list (node-list-first those)))
                          (titles-lines those))
                        #f #f 1))))))))

;; (the heading of a list of figures is made with the first figure)
(mode titles-heading
  (default (contents-heading (gentext (string-append "list-" (gi (current-node))) (current-node)))))

(define (titles-lines nl)
  (let loop ((rest nl) (out (empty-sosofo)))
    (if (node-list-empty? rest)
        out
        (loop (node-list-rest rest)
              (sosofo-append out
                (with-mode titles-line (process-node-list (node-list-first rest))))))))

(mode titles-line
  (default
    (let ((nd (current-node)))
      (make paragraph
        quadding: 'start
        (make link
          destination: (node-list-address nd)
          (literal (number-prefix nd))
          (title-again nd)
          (make leader (literal " ."))
          (before-page)
          (page-of nd))))))

;; A toc, a lot written into the document: the document's own entries are
;; set as they stand; one without any is the generated contents of what it
;; stands in.
(element toc
  (let ((nd (current-node)))
    (component-pages nd
      (if (node-list-empty? (children-except nd %division-front%))
          (sosofo-append
            (process-node-list (children-in nd %division-front%))
            (if (node-list-empty? (title-of nd))
                (with-mode contents-heading (process-node-list nd))
                (empty-sosofo))
            (contents-lines (children (parent nd))))
          (sosofo-append
            (if (node-list-empty? (title-of nd))
                (with-mode contents-heading (process-node-list nd))
                (empty-sosofo))
            (process-children))))))

(element tocdiv
  (make display-group
    space-before: %para-sep%
    start-indent: (+ (inherited-start-indent) 1.5em)
    (process-children)))

(element tocentry
  (make paragraph
    quadding: 'start
    (process-children)))

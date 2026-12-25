;; labels.dsl -- what an element is called: its title, its number, and
;; what a heading, the contents and a reference make of them.
;;
;; A number is worked out from where the element stands -- how many of its
;; name come before it under the same chapter, the same section -- and from
;; nothing else: it is the same in the heading, in the contents and in
;; every reference, and it needs no walk through the document that the
;; engine has not already made (the engine counts each name once).

;; --------------------------------------------------------------- the kinds

;; What begins a page of its own in a book, with its own running head.
(define %components%
  '("preface" "chapter" "appendix" "article" "topic" "glossary"
    "bibliography" "index" "setindex" "colophon" "dedication"
    "acknowledgements" "refentry" "toc"))

(define %sections%
  '("section" "sect1" "sect2" "sect3" "sect4" "sect5" "simplesect"
    "refsection" "refsect1" "refsect2" "refsect3" "refsynopsisdiv"
    "refnamediv" "glossdiv" "bibliodiv" "indexdiv" "qandadiv" "tocdiv"
    "taskprerequisites" "taskrelated" "tasksummary"))

(define %admonitions% '("note" "tip" "important" "caution" "warning" "danger"))

;; ------------------------------------------------------------------ titles

;; The title of an element: its own child, or that of its info. An empty
;; list where it has none.
(define (title-of nd)
  (let ((own (first-child nd "title")))
    (if (node-list-empty? own)
        (let ((info (first-child nd "info")))
          (if (node-list-empty? info) info (first-child info "title")))
        own)))

(define (titleabbrev-of nd)
  (let ((own (first-child nd "titleabbrev")))
    (if (node-list-empty? own)
        (let ((info (first-child nd "info")))
          (if (node-list-empty? info) info (first-child info "titleabbrev")))
        own)))

;; The element a title is the title of.
(define (titled-by title)
  (let ((p (parent title)))
    (if (equal? (gi p) "info") (parent p) p)))

;; The text of an element's title where it is shown again -- in the
;; contents, in a running head, in a reference: the title's content, or the
;; word for the element where it has no title (a glossary, an index).
(define (title-again nd)
  (let ((title (title-of nd)))
    (cond ((not (node-list-empty? title))
           (with-mode again (process-node-list title)))
          ((equal? (gi nd) "refentry") (refentry-name-again nd))
          (else (literal (element-word nd))))))

;; The same, short where the element has a short title.
(define (short-title-again nd)
  (let ((short (titleabbrev-of nd)))
    (if (node-list-empty? short)
        (title-again nd)
        (with-mode again (process-node-list short)))))

;; What is shown again shows its text and nothing that hangs on it.
(mode again
  (element title (process-children))
  (element titleabbrev (process-children))
  (element subtitle (process-children))
  (element footnote (empty-sosofo))
  (element indexterm (empty-sosofo))
  (element anchor (empty-sosofo))
  (element remark (empty-sosofo))
  (element xref (xref-text-short))
  (element link (process-children)))

;; ----------------------------------------------------------------- numbers

;; The chapter, appendix or article an element is numbered in; an empty
;; list where it is in none.
(define (numbered-in nd)
  (ancestor-named nd '("chapter" "appendix" "article" "preface" "refentry" "topic")))

;; How many elements of this name come before this one, itself counted,
;; since its chapter began; through the document where it is in none.
(define (number-in-component nd)
  (let ((in (numbered-in nd)))
    (if (node-list-empty? in)
        (element-number nd)
        (cadr (element-number-list (list (gi in) (gi nd)) nd)))))

;; The number of a part: among the parts of its book -- in a set of
;; books every book begins at I, as its chapters begin at 1 --, through
;; the document where it stands in no book.
(define (part-number nd)
  (if (inside? nd '("book"))
      (cadr (element-number-list (list "book" "part") nd))
      (element-number nd)))

;; The number of a chapter: through its book, parts not counted. Of an
;; appendix: among those that stand with it.
(define (chapter-number nd)
  (if (inside? nd '("book"))
      (cadr (element-number-list (list "book" (gi nd)) nd))
      (element-number nd)))

(define (appendix-number nd)
  (if (equal? (gi (parent nd)) "part")
      (chapter-number nd)
      (child-number nd)))

;; The level of a section: 1 for one right under a chapter.
(define (section-level nd)
  (let ((g (gi nd)))
    (cond ((equal? g "sect1") 1)
          ((equal? g "sect2") 2)
          ((equal? g "sect3") 3)
          ((equal? g "sect4") 4)
          ((equal? g "sect5") 5)
          ((equal? g "refsect1") 1)
          ((equal? g "refsect2") 2)
          ((equal? g "refsect3") 3)
          ((and (equal? g "simplesect") (= (depth-in nd %sections%) 0))
           %default-simplesect-level%)
          (else (+ 1 (depth-in nd %sections%))))))

;; Is this section one that is numbered?
(define (numbered-section? nd)
  (and %section-autolabel%
       (named? nd '("section" "sect1" "sect2" "sect3" "sect4" "sect5"))
       (let ((in (ancestor-named nd %components%)))
         (or (node-list-empty? in)
             (named? in '("chapter" "appendix" "article"))
             (and %label-preface-sections% (equal? (gi in) "preface"))))))

;; ------------------------------------------------------------------ labels

;; The label of an element -- "3", "B", "IV", "3.2.1", "2.4" -- or #f where
;; it has none. What a document says in the attribute label is the label.
(define (label-of nd)
  (let ((g (gi nd))
        (said (attr-text "label" nd)))
    (cond (said said)
          ((equal? g "chapter")
           (if %chapter-autolabel% (number->string (chapter-number nd)) #f))
          ((equal? g "appendix")
           (if %chapter-autolabel% (format-number (appendix-number nd) "A") #f))
          ((equal? g "part") (format-number (part-number nd) "I"))
          ((member g %sections%)
           (if (numbered-section? nd) (section-label nd) #f))
          ((member g '("figure" "table" "example"))
           (formal-label nd))
          ((equal? g "equation")
           (if %equation-autolabel% (formal-label nd) #f))
          ((equal? g "step") (step-label nd))
          ((equal? g "listitem")
           (if (equal? (gi (parent nd)) "orderedlist") (item-label nd) #f))
          ((equal? g "production") (number->string (element-number nd)))
          (else #f))))

(define (section-label nd)
  (let* ((up (parent nd))
         (above (cond ((member (gi up) %sections%) (label-of up))
                      ((named? up '("chapter" "appendix")) (label-of up))
                      (else #f)))
         (own (number->string (child-number nd))))
    (if above (string-append above "." own) own)))

(define (formal-label nd)
  (let* ((in (ancestor-named nd '("chapter" "appendix")))
         (above (if (and %formal-number-by-component% (not (node-list-empty? in)))
                    (label-of in)
                    #f)))
    (if above
        (string-append above %formal-number-sep% (number->string (number-in-component nd)))
        (number->string (if %formal-number-by-component%
                            (number-in-component nd)
                            (element-number nd))))))

;; A step: 1, a, i, A, I by how deep it is.
(define (step-label nd)
  (format-number (child-number nd)
                 (case (modulo (depth-in nd '("substeps" "stepalternatives")) 5)
                   ((0) "1") ((1) "a") ((2) "i") ((3) "A") (else "I"))))

;; The label and the title of an element as its heading and the contents
;; say them: what stands before the title, "" where nothing does.
(define (heading-prefix nd)
  (let ((label (label-of nd))
        (g (gi nd)))
    (cond ((not label) "")
          ((and %component-label-with-name%
                (member g '("chapter" "appendix" "part")))
           (string-append (fill-in (gentext (string-append "label-" g) nd) "%n" label)
                          %label-title-sep%))
          (else (string-append label %label-title-sep%)))))

;; The same without the word: "3. " and never "Chapter 3. ".
(define (number-prefix nd)
  (let ((label (label-of nd)))
    (if label (string-append label %label-title-sep%) "")))

;; ---------------------------------------------------------- formal objects

;; What stands before a formal object's title: "Figure 2.3. ".
(define (formal-prefix nd)
  (let ((label (label-of nd)))
    (if label
        (string-append (element-word nd) " " label %label-title-sep%)
        "")))

(define (title-after? nd)
  (case (gi nd)
    (("figure") %figure-title-after%)
    (("table") %table-title-after%)
    (("example") %example-title-after%)
    (else #f)))

(define (peril? nd) (named? nd '("caution" "warning" "danger")))

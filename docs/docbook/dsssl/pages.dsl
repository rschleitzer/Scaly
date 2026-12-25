;; pages.dsl -- the page: its paper, its margins, its running head and foot,
;; and which elements begin pages of their own.
;;
;; A set or a book makes its pages piece by piece: the title page, the
;; contents, and then every component -- a chapter, an appendix, a
;; preface -- a sequence of pages of its own, which begins a page and has
;; the component's title at its head. Any other document, an article or a
;; chapter or a single section, is one sequence of pages.

;; Does this document make its pages piece by piece?
(define (paged-by-parts? nd)
  (named? (document-element nd) '("set" "book")))

;; Does this component make its own pages? Not inside another component (a
;; glossary in a chapter), and not where the body is one flow.
(define (own-pages? nd)
  (and %component-pages%
       (paged-by-parts? nd)
       (not (inside? nd %components%))))

;; What comes before the first chapter of a book has small Roman page
;; numbers.
(define (front-matter? nd)
  (or (named? nd '("toc" "dedication" "acknowledgements"))
      (and (equal? (gi nd) "preface")
           (node-list-empty? (select-elements (preced nd) "chapter")))))

;; The running head of an element: its number and its title, as short as
;; the document has it.
(define (running-head nd)
  (make sequence
    font-posture: 'italic
    font-weight: 'medium
    font-size: (* %bf-size% %smaller-size-factor%)
    (if (and %chap-app-running-head-autolabel%
             (named? nd '("chapter" "appendix")))
        (literal (heading-prefix nd))
        (empty-sosofo))
    (short-title-again nd)))

(define (running-foot)
  (make sequence
    font-posture: 'upright
    font-weight: 'medium
    font-size: (* %bf-size% %smaller-size-factor%)
    (page-number-sosofo)))

;; Do the pages of this element begin at 1 again? Those of the first
;; chapter do -- of whatever is the first of its book that is numbered 1,
;; 2, 3, behind the pages numbered i, ii --, and the pages behind them go
;; on counting (%page-numbers-begin-with-text%); those of every chapter
;; where %page-number-restart% says so.
(define (restart-pages? nd format)
  (and (gi nd)
       (or (and %page-numbers-begin-with-text%
                (equal? format "1")
                (first-numbered? nd))
           ;; (only what is numbered 1, 2, 3: a preface goes on behind
           ;; the pages before it, or the contents would name "i" twice)
           (and (own-pages? nd)
                (equal? format "1")
                (or (and %page-number-restart% (member (gi nd) %components%) #t)
                    (and %article-page-number-restart% (equal? (gi nd) "article")))))))

;; Is this the first of its book whose pages are numbered 1, 2, 3?
(define (first-numbered? nd)
  (if (equal? (gi nd) "book")
      #t
      (let ((book (ancestor-named nd '("book"))))
        (and (not (node-list-empty? book))
             (node-list=? nd (first-numbered-in (children book)))))))

(define (first-numbered-in nl)
  (let loop ((rest nl))
    (if (node-list-empty? rest)
        (empty-node-list)
        (let* ((c (node-list-first rest))
               (g (gi c)))
          (cond ((not g) (loop (node-list-rest rest)))
                ((member g '("part" "reference"))
                 (if (part-page? c)
                     c
                     (let ((in (first-numbered-in (children c))))
                       (if (node-list-empty? in) (loop (node-list-rest rest)) in))))
                ((and (member g %components%) (not (front-matter? c))) c)
                (else (loop (node-list-rest rest))))))))

;; How wide a column of the text is where a node stands: the width of the
;; text where there is one column; on a title page the columns are the
;; title page's.
(define (text-column-width #!optional (nd (current-node)))
  (let ((columns (if (on-titlepage? nd) %titlepage-n-columns% %page-n-columns%)))
    (if (> columns 1)
        (/ (- %text-width% (* (- columns 1) %page-column-sep%)) columns)
        %text-width%)))

;; Is this node set on a title page -- in the info of a set, a book, a
;; part or a reference?
(define (on-titlepage? nd)
  (let ((info (ancestor-named nd '("info"))))
    (and (not (node-list-empty? info))
         (named? (parent info) '("set" "book" "part" "reference"))
         #t)))

;; Text in several columns is the engine's: so many on a page, so far
;; apart, the last page of a sequence with columns of one height.
(declare-characteristic page-n-columns
  "UNREGISTERED::James Clark//Characteristic::page-n-columns" 1)
(declare-characteristic page-column-sep
  "UNREGISTERED::James Clark//Characteristic::page-column-sep" 36pt)
(declare-characteristic page-balance-columns?
  "UNREGISTERED::James Clark//Characteristic::page-balance-columns?" #f)

;; A sequence of pages for an element: `format` is how its pages are
;; numbered ("1", "i"), `head` what stands at their head from the second
;; page on -- (empty-sosofo) for nothing.
;; What the end of an element is, looked at from its end: 'empty where an
;; element without content is met before anything set, 'set where
;; something set is met first, 'nothing where the element holds neither.
;; What is not surely set -- an element declared EMPTY, what the
;; stylesheets show nowhere or elsewhere -- counts as nothing.
(define %set-nowhere%
  '("refmeta" "keywordset" "subjectset" "itermset" "titleabbrev" "cover"
    "extendedlink" "meta" "biblioid" "alt" "locator" "arc" "segtitle"
    "mml:mphantom" "videoobject" "audioobject" "textobject" "colspec"
    "spanspec" "col" "colgroup" "areaspec" "subject" "anchor" "footnote"))

(define (end-of nd)
  (let ((g (gi nd)))
    (cond ((member g %empty-elements%) 'nothing)
          ((member g %set-nowhere%) 'nothing)
          ((and (equal? g "indexterm") (not %show-indexterms%)) 'nothing)
          ((and (equal? g "remark") (not %show-comments%)) 'nothing)
          ((and (equal? g "annotation") (not %show-annotations%)) 'nothing)
          ((empty-element? nd) 'empty)
          ((and (title-after? nd)
                (not (node-list-empty? (title-of nd)))
                (empty-element? (title-of nd)))
           'empty)
          ((and (equal? g "info")
                (not (named? (parent nd) '("set" "book" "article" "part" "reference"))))
           (end-of-nodes (children-in nd '("title" "subtitle"))))
          (else (end-of-nodes (children nd))))))

(define (end-of-nodes nl)
  (let loop ((rest (node-list-reverse nl)))
    (if (node-list-empty? rest)
        'nothing
        (let* ((nd (node-list-first rest))
               (state (cond ((gi nd) (end-of nd))
                            ((blank-string? (data nd)) 'nothing)
                            (else 'set))))
          (if (equal? state 'nothing) (loop (node-list-rest rest)) state)))))

;; Is the end of what these nodes make on their pages open -- an element
;; without content with nothing set behind it, or nothing set at all?
(define (open-end? nl)
  (not (equal? (end-of-nodes nl) 'set)))

;; The same for a component, whose notes stand behind its text -- or at
;; the foot of its pages, where one that holds an element without content
;; may be on any of them.
(define (open-end-of-component? nd)
  (let ((notes (if (inside? nd %components%)
                   (empty-node-list)
                   (select-elements (descendants nd) "footnote"))))
    (or (open-end? nd)
        (and (not (node-list-empty? notes))
             (if bop-footnotes
                 (holds-empty? notes)
                 (not (equal? (end-of-nodes (children (node-list-first (node-list-reverse notes)))) 'set)))))))

;; Does any of these nodes hold an element without content? (For pages
;; that are not set in the order of the document: a title page.)
(define (holds-empty? nl)
  (let loop ((rest nl))
    (cond ((node-list-empty? rest) #f)
          ((not (gi (node-list-first rest))) (loop (node-list-rest rest)))
          ((member (gi (node-list-first rest)) %empty-elements%) (loop (node-list-rest rest)))
          ((empty-element? (node-list-first rest)) #t)
          ((holds-empty? (children (node-list-first rest))) #t)
          (else (loop (node-list-rest rest))))))

(define (pages-for format head content #!optional (open? #t) (restart? #f) (columns %page-n-columns%))
  (make simple-page-sequence
    page-width: %page-width%
    page-height: %page-height%
    left-margin: %left-margin%
    right-margin: %right-margin%
    top-margin: %top-margin%
    bottom-margin: %bottom-margin%
    header-margin: %header-margin%
    footer-margin: %footer-margin%
    page-number-format: format
    page-number-restart?: (or restart? (restart-pages? (current-node) format))
    page-n-columns: columns
    page-column-sep: %page-column-sep%
    page-balance-columns?: %page-balance-columns?%
    min-leading: %min-leading%
    font-family-name: %body-font-family%
    font-size: %bf-size%
    font-weight: 'medium
    font-posture: 'upright
    line-spacing: (leading %bf-size%)
    quadding: %default-quadding%
    hyphenate?: %hyphenation%
    language: (language-above (current-node))
    country: (country-above (current-node))
    start-indent: %body-start-indent%
    input-whitespace-treatment: 'collapse
    left-header: (if %two-side%
                     (if-first-page (empty-sosofo) (if-front-page (empty-sosofo) head))
                     (empty-sosofo))
    right-header: (if %two-side%
                      (if-first-page (empty-sosofo) (if-front-page head (empty-sosofo)))
                      (if-first-page (empty-sosofo) head))
    left-footer: (if %two-side%
                     (if-front-page (empty-sosofo) (running-foot))
                     (empty-sosofo))
    center-footer: (if %two-side% (empty-sosofo) (running-foot))
    right-footer: (if %two-side%
                      (if-front-page (running-foot) (empty-sosofo))
                      (empty-sosofo))
    content
    (if open? (pages-end) (empty-sosofo))))

;; What a sequence of pages ends with where its end is OPEN: a paragraph
;; of no height that holds a rule of no size IN ITS LINE. The engine tells
;; whoever edits where an element without content stands when the next
;; thing is put on the page, and makes a page only for what has a place on
;; one: without this an empty paragraph at the end of a document had no
;; place, and a document of nothing but empty elements no page.
;;
;; It must leave no ink. A rule on a line of its own (orientation:
;; 'horizontal) of no length is still DRAWN by the engine -- a stroke from
;; a point to the same point, a speck on the last page of every chapter;
;; a rule in a line is a place in the line and nothing drawn. (An empty
;; paragraph, an empty sequence or line-field in one, an empty group make
;; no area at all and do not serve.) tests/sheets/core.py holds that no
;; page has a drawing of no size.
;;
;; And it must cost no page. It stands behind the room the last block
;; asks for under itself, and where that room did not fit on the page any
;; more, it stood alone on the next: a page of a head and a number at the
;; end of a chapter. So it is made only where it is needed -- where
;; nothing set stands behind the last element without content
;; (open-end?). There the page it may begin is the page the next line
;; typed would begin too.
;;
;; A dazzle of 2026-12-24 puts the marks at the end of a sequence of
;; pages on its last page by itself, and draws nothing for a rule of no
;; length. This stays for an older one: a copy of the stylesheets may
;; meet it, and with the newer one it is a place of no height.
(define (pages-end)
  (make paragraph
    font-size: 0pt
    line-spacing: 0pt
    min-leading: 0pt
    space-before: 0pt
    space-after: 0pt
    keep-with-previous?: #t
    (make rule
      orientation: 'escapement
      length: 0pt
      line-thickness: 0pt)))

;; The pages of a component, or -- where it stands in pages already -- a
;; group in them.
(define (component-pages nd content)
  (if (own-pages? nd)
      (pages-for (if (front-matter? nd) "i" "1")
                     (if %chap-app-running-heads% (running-head nd) (empty-sosofo))
                     content
                     (open-end-of-component? nd))
      (make display-group
        space-before: (* 2 %block-sep%)
        space-after: %block-sep%
        break-before: (if (or (and %refentry-new-page% (equal? (gi nd) "refentry"))
                              (and %index-new-page% (named? nd '("index" "setindex"))))
                          'page
                          #f)
        keep: (if (and %refentry-keep% (equal? (gi nd) "refentry")) 'page #f)
        content)))

;; A document that is not a set or a book is one sequence of pages, whatever
;; its document element is -- also a single paragraph.
(root
  (let ((top (node-property 'document-element (current-node) default: (empty-node-list))))
    (if (and (not (node-list-empty? top)) (named? top '("set" "book")))
        (process-children)
        (pages-for "1"
                       (if (and %chap-app-running-heads%
                                (not (node-list-empty? top))
                                (not (node-list-empty? (title-of top))))
                           (running-head top)
                           (empty-sosofo))
                       (process-children)
                       (or (node-list-empty? top) (open-end-of-component? top))))))

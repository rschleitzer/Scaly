;; html-book.dsl -- sets, books, parts, chapters and sections in HTML:
;; what each makes on its page, its heading, its title matter, and the
;; contents.
;;
;; As on the printed page a title is made by its own rule, which asks
;; what it is the title of; the number before it is the stylesheet's,
;; the text is the document's.

;; -------------------------------------------------------------- headings

;; What has a heading: the level of a heading is counted by how many of
;; these an element stands in on its page.
(define %html-headed%
  (append '("set" "book" "part" "reference") %components% %sections%))

;; The level of the heading of an element: 1 for the element a page is
;; the page of, one more for each headed element between it and that; 6
;; at most.
(define (heading-level-of owner)
  (let loop ((n owner) (level 1))
    (cond ((or (page? n) (top-element? n)) (if (> level 6) 6 level))
          (else (loop (parent n)
                      (if (member (gi (parent n)) %html-headed%) (+ level 1) level))))))

(define (heading-name owner)
  (string-append "h" (number->string (heading-level-of owner))))

;; The heading of an element: its label, and the text given. Where the
;; title of the document is its text, the heading has the title's name.
(define (heading owner content #!optional (id #f))
  (let ((prefix (heading-prefix owner)))
    (hb (heading-name owner) (list (list "class" "title") (list "id" id))
      (label-before prefix)
      content)))

;; ------------------------------------------------------------------ titles

(element title (title-for (titled-by (current-node))))

(define (title-for owner)
  (let ((g (gi owner)))
    (cond ((and (equal? (gi (parent (current-node))) "info")
                (not (node-list-empty? (first-child owner "title"))))
           ;; (a second title, in the info of what has one: a line, and
           ;; no second heading)
           (elb "p" (title-content)))
          ((member g %html-headed%)
           (heading owner (title-content) (attr-text "xml:id")))
          ((member g '("figure" "example" "equation"))
           (elb "figcaption"
             (label-before (formal-prefix owner))
             (title-content)))
          ((and (equal? g "table") (not (table-in-html? owner)))
           ;; (a table that is a picture has no table of HTML to be the
           ;; caption of)
           (elb "p"
             (label-before (formal-prefix owner))
             (title-content)))
          ((equal? g "table")
           (elb "caption"
             (label-before (formal-prefix owner))
             (title-content)))
          ((equal? g "formalpara")
           ;; (run into the paragraph, by the paragraph's rule)
           (empty-sosofo))
          ((member g '("procedure" "task"))
           (elb "p"
             (label-before (formal-prefix owner))
             (title-content)))
          (else (elb "p" (title-content))))))

;; What a title holds; a footnote called in it is called where the title
;; stands, and nowhere it is shown again.
(define (title-content)
  (process-children))

(element subtitle
  (elb-with "p" '(("role" "doc-subtitle")) (process-children)))

;; A short title stands where a title is shown again, and nowhere in the
;; text.
(element titleabbrev (empty-sosofo))

;; A heading that is no section's: of the level its renderas says, or of
;; that of a section beside it.
(element bridgehead
  (let* ((as (attr "renderas"))
         (said (cond ((equal? as "sect1") 1)
                     ((equal? as "sect2") 2)
                     ((equal? as "sect3") 3)
                     ((equal? as "sect4") 4)
                     ((equal? as "sect5") 5)
                     (else #f)))
         (here (heading-level-of (current-node)))
         (level (if said (+ 1 said) here)))
    (elb (string-append "h" (number->string (if (> level 6) 6 level)))
      (process-children))))

;; ------------------------------------------------------ a set and a book

(element set (division))
(element book (division))

;; A set or a book: on its page its title matter and its contents; what
;; it holds is pages of its own, or follows where the whole document is
;; one page.
(define (division)
  (let* ((nd (current-node))
         (body (children-except nd %division-front%)))
    (in-page nd
      (elb "section"
        (line-end)
        (if (titlepage-wanted? nd)
            (titlepage nd)
            (process-node-list (chosen (titlepage-candidates nd) '("title" "subtitle"))))
        ($html-under-title$ nd)
        (if (contents-wanted? nd)
            (contents nd)
            (page-contents nd))
        (lists-of-titles nd)
        (process-node-list body)))))

;; ------------------------------------------------ a part and a reference

(element part (part))
(element reference (part))

(define (part)
  (let* ((nd (current-node))
         (front '("title" "subtitle" "titleabbrev" "info" "partintro"))
         (intro (children-in nd '("partintro"))))
    (in-page nd
      (elb "section"
        (line-end)
        (if (titlepage-wanted? nd)
            (titlepage nd)
            (process-node-list (chosen (titlepage-candidates nd) '("title" "subtitle"))))
        (process-node-list intro)
        (if (contents-wanted? nd)
            (contents nd)
            (page-contents nd))
        (process-node-list (children-except nd front))))))

;; ------------------------------------------------------------- components

(element preface (component))
(element chapter (component))
(element appendix (component))
(element article (component))
(element topic (component))
(element colophon (component))
(element dedication (component))
(element acknowledgements (component))
(element glossary (component))
(element bibliography (component))
(element index (component))
(element setindex (component))
(element refentry (component))

;; A component: its heading -- the word for it where the document gives
;; it no title --, the contents of its page, and what it holds.
(define (component)
  (let* ((nd (current-node))
         (g (gi nd))
         (body (children-except nd %division-front%)))
    (in-page nd
      (elb (if (equal? g "article") "article" "section")
        (line-end)
        (cond ((equal? g "refentry")
               (heading nd (refentry-name-again nd)))
              ((and (node-list-empty? (title-of nd))
                    (named? nd '("glossary" "bibliography" "index" "setindex" "colophon"
                                 "toc" "acknowledgements" "dedication")))
               (heading nd (literal (element-word nd))))
              (else (empty-sosofo)))
        (cond ((equal? g "article")
               (sosofo-append
                 (if (titlepage-wanted? nd)
                     (titlepage nd)
                     (process-node-list (chosen (titlepage-candidates nd) '("title" "subtitle"))))
                 ($html-under-title$ nd)
                 (if (contents-wanted? nd) (contents nd) (page-contents nd))))
              (else
               (sosofo-append
                 (process-node-list (children-in nd %division-front%))
                 (page-contents nd))))
        (if (equal? g "glossary")
            (glossary-body nd)
            (process-node-list body))
        (if (and (member g '("index" "setindex")) (index-made? nd))
            (index-made nd)
            (empty-sosofo))))))

;; ---------------------------------------------------------------- sections

(element section (section))
(element sect1 (section))
(element sect2 (section))
(element sect3 (section))
(element sect4 (section))
(element sect5 (section))
(element simplesect (section))
(element refsection (section))
(element refsect1 (section))
(element refsect2 (section))
(element refsect3 (section))
(element refsynopsisdiv (section))
(element glossdiv (section))
(element bibliodiv (section))
(element indexdiv (section))
(element qandadiv (section))
(element taskprerequisites (section))
(element taskrelated (section))
(element tasksummary (section))

(define (section)
  (let ((nd (current-node)))
    (if (and (page? nd) (not (top-element? nd)))
        (html-page nd
          (elb "section"
            (line-end)
            (process-node-list (children-in nd %division-front%))
            (page-contents nd)
            (process-node-list (children-except nd %division-front%))))
        (elb "section"
          (line-end)
          (if (equal? (gi nd) "glossdiv")
              (sosofo-append
                (process-node-list (children-in nd %division-front%))
                (glossary-body nd))
              (process-children))))))

;; The introduction of a part.
(element partintro (elb "div" (process-children)))

;; ----------------------------------------------------------- title matter

;; The title matter of a set, a book, a part, a reference, an article:
;; at the head what the first list of its title page names (structure.dsl:
;; the title, the authors), under it what the second names, and what
;; neither names where that is wanted (%titlepage-shows-rest%). What both
;; name stands once, at the head.
(define (titlepage owner)
  (let* ((all (not-chosen (titlepage-candidates owner) %titlepage-never%))
         (recto (recto-names owner))
         (verso (verso-names owner))
         (front (chosen all recto))
         (behind (not-chosen all recto))
         (listed (chosen behind verso))
         (rest (if %titlepage-shows-rest% (not-chosen behind verso) (empty-node-list))))
    (sosofo-append
      (hb "header" '(("class" "titlepage"))
        (line-end)
        (process-node-list front))
      (if (and (node-list-empty? listed) (node-list-empty? rest))
          (empty-sosofo)
          (hb "div" '(("class" "titlepage-more"))
            (line-end)
            (process-node-list listed)
            (process-node-list rest))))))

;; The info of a set, a book, an article, a part is shown, each child by
;; its own rule; of anything else only the title and the subtitle are.
(element info
  (let ((owner (parent (current-node))))
    (if (named? owner '("set" "book" "article" "part" "reference"))
        (process-children)
        (process-node-list (children-in (current-node) '("title" "subtitle"))))))

;; What of an info is for programs and for a library's catalogue.
(element keywordset (empty-sosofo))
(element subjectset (empty-sosofo))
(element itermset (empty-sosofo))
(element cover (empty-sosofo))
(element extendedlink (empty-sosofo))
(element locator (empty-sosofo))
(element arc (empty-sosofo))
(element meta (empty-sosofo))
(element (info biblioid) (empty-sosofo))

;; A line of the title matter where it stands in an info, a piece of a
;; line where it stands in one.
(define (line-or-inline)
  (cond ((set-in-line? (current-node)) (linked (el "span" (process-children))))
        ((text-only? (current-node)) (elb "p" (process-children)))
        (else (elb "div" (process-children)))))

(element author (line-or-inline))
(element editor (line-or-inline))
(element othercredit (line-or-inline))
(element collab (line-or-inline))
(element (info orgname) (elb "p" (process-children)))
(element (info org) (elb "p" (process-children)))
(element (info pubdate) (elb "p" (process-children)))
(element (info date) (elb "p" (process-children)))
(element (info edition) (elb "p" (process-children)))
(element (info releaseinfo) (elb "p" (process-children)))
(element (info publishername) (elb "p" (process-children)))
(element (info bibliomisc) (elb "p" (process-children)))
(element (info volumenum) (elb "p" (process-children)))

(element authorgroup
  (if (set-in-line? (current-node))
      (el "span" (process-children))
      (elb "div" (line-end) (process-children))))

;; "Copyright (c) 2026 the holder".
(element copyright
  (let ((content (sosofo-append
                   (literal (gentext "copyright") " \U-00A9; ")
                   (process-children))))
    (if (set-in-line? (current-node))
        (el "span" content)
        (elb "p" content))))

(element (copyright year)
  (el "span"
    (process-children)
    (literal (if (equal? (gi (next-element (current-node))) "year") ", " " "))))

(element (copyright holder)
  (el "span"
    (process-children)
    (literal (if (node-list-empty? (next-element (current-node))) "" ", "))))

(element legalnotice (elb "div" (line-end) (process-children)))

(element abstract (elb "div" (line-end) (process-children)))

;; The history of a document is there for whoever asks: under its
;; title, closed. In a line it is its text.
(element revhistory
  (let ((nd (current-node)))
    (if (set-in-line? nd)
        (el "span" (literal (text-of nd)))
        (elb "details"
          (hb "summary" '()
            (if (node-list-empty? (title-of nd))
                (literal (gentext "revhistory" nd))
                (title-again nd)))
          (process-node-list (children-except nd '("title" "titleabbrev" "info")))))))

(element revision (elb "div" (line-end) (process-children)))

(element (revision revnumber)
  (elb "p"
    (literal (gentext "revision") " ")
    (process-children)))

(element revremark
  (if (set-in-line? (current-node))
      (el "span" (process-children))
      (elb "p" (process-children))))

(element affiliation
  (if (set-in-line? (current-node))
      (el "span" (literal " ") (spaced-children ", "))
      (elb "p" (spaced-children ", "))))

(element publisher
  (if (set-in-line? (current-node))
      (el "span" (spaced-children ", "))
      (elb "p" (spaced-children ", "))))

(element confgroup
  (if (set-in-line? (current-node))
      (el "span" (spaced-children ", "))
      (elb "p" (spaced-children ", "))))

;; ---------------------------------------------------------------- contents

;; A line of the contents: the label and the title of an element, as a
;; link to it.
(define (contents-link nd)
  (h "a" (list (list "href" (address-of nd)))
    (label-before (heading-prefix nd))
    (title-again nd)))

;; The contents of a set, a book, a part, an article, as on the printed
;; page: a line for each part, each component and each section down to
;; %toc-section-depth%.
(define (contents nd)
  (contents-nav nd "toc" (gentext "contents" nd) (contents-list (children nd))))

(define (contents-nav nd class word lines)
  (hb "nav" (list (list "class" class) (list "aria-label" word))
    (line-end)
    (hb "p" '(("class" "toc-title")) (literal word))
    lines))

;; The list of the lines for these nodes, under each that for what it
;; holds; (empty-sosofo) where none of them has a line.
(define (contents-list nl)
  (let ((lines (let loop ((rest nl) (out (empty-sosofo)) (any? #f))
                 (if (node-list-empty? rest)
                     (if any? out #f)
                     (let ((nd (node-list-first rest)))
                       (if (contents-line? nd)
                           (loop (node-list-rest rest)
                                 (sosofo-append out
                                   (hb "li" (list (list "class" (gi nd)))
                                     (contents-link nd)
                                     (contents-list (children nd))))
                                 #t)
                           (loop (node-list-rest rest) out any?)))))))
    (if lines
        (hb "ol" '() (line-end) lines)
        (empty-sosofo))))

;; The contents of a page: what its element holds that has a heading --
;; the pages under it and the sections on it --, down to
;; %html-page-toc-depth%. Nothing where it holds none.
(define %html-page-toc-names%
  (append '("book" "part" "reference")
          '("preface" "chapter" "appendix" "article" "topic" "glossary"
            "bibliography" "index" "setindex" "colophon" "dedication"
            "acknowledgements" "refentry")
          '("section" "sect1" "sect2" "sect3" "sect4" "sect5" "simplesect"
            "refsection" "refsect1" "refsect2" "refsect3" "refsynopsisdiv"
            "glossdiv" "bibliodiv" "indexdiv" "qandadiv")))

(define (page-contents nd)
  (if (and (page? nd) (> %html-page-toc-depth% 0))
      (let ((lines (page-contents-list (children nd) 1)))
        (if lines
            (contents-nav nd "toc page-toc"
              (if (node-list-empty? (pages-under nd))
                  (gentext "html-on-this-page" nd)
                  (gentext "contents" nd))
              lines)
            (empty-sosofo)))
      (empty-sosofo)))

(define (page-contents-list nl depth)
  (let ((lines (let loop ((rest nl) (out (empty-sosofo)) (any? #f))
                 (if (node-list-empty? rest)
                     (if any? out #f)
                     (let ((nd (node-list-first rest)))
                       (if (member (gi nd) %html-page-toc-names%)
                           (loop (node-list-rest rest)
                                 (sosofo-append out
                                   (hb "li" (list (list "class" (gi nd)))
                                     (contents-link nd)
                                     (if (< depth %html-page-toc-depth%)
                                         (let ((under (page-contents-list (children nd) (+ depth 1))))
                                           (if under under (empty-sosofo)))
                                         (empty-sosofo))))
                                 #t)
                           (loop (node-list-rest rest) out any?)))))))
    (if lines
        (hb "ol" '() (line-end) lines)
        #f)))

;; A list of the figures (tables, examples, equations) of a book, where
;; one is wanted (%generate-book-lot-list%) and the book has any.
(define (lists-of-titles nd)
  (let loop ((names %generate-book-lot-list%) (out (empty-sosofo)))
    (if (null? names)
        out
        (loop (cdr names)
              (let ((those (select-elements (descendants nd) (car names))))
                (if (node-list-empty? those)
                    out
                    (sosofo-append out
                      (contents-nav nd "toc lot"
                        (gentext (string-append "list-" (car names)) nd)
                        (hb "ol" '()
                          (line-end)
                          (let lines ((rest those) (made (empty-sosofo)))
                            (if (node-list-empty? rest)
                                made
                                (lines (node-list-rest rest)
                                       (sosofo-append made
                                         (hb "li" '()
                                           (h "a" (list (list "href" (address-of (node-list-first rest))))
                                             (label-before (number-prefix (node-list-first rest)))
                                             (title-again (node-list-first rest)))))))))))))))))

;; A toc written into the document: its own entries as they stand; one
;; without any is the contents of what it stands in.
(element toc
  (let ((nd (current-node)))
    (if (node-list-empty? (children-except nd %division-front%))
        (contents-nav nd "toc"
          (if (node-list-empty? (title-of nd)) (gentext "contents" nd) (text-of (title-of nd)))
          (contents-list (children (parent nd))))
        (elb "nav"
          (line-end)
          (if (node-list-empty? (title-of nd))
              (hb "p" '(("class" "toc-title")) (literal (gentext "contents" nd)))
              (empty-sosofo))
          (process-children)))))

(element (toc title) (elb-classed "p" "toc-title" (process-children)))
(element tocdiv (elb "div" (line-end) (process-children)))
(element tocentry (elb "p" (linked (process-children))))

;; book.dsl -- sets, books, parts and what stands at their beginning; the
;; components of a book.
;;
;; A title page is no rearrangement: it is the title, the subtitle and the
;; info of the book set where the document has them, each by its own rule,
;; on pages before the contents. What an author types into the title on
;; the title page is typed into the book's title.

;; -------------------------------------------------------- a set and a book

;; A set of which one book is set alone (%set-book%) is that book and
;; nothing else: no title page of the set, no contents of it, no other
;; book. An ID that no book of the document has stops the engine with
;; the parameter's name, so that a run for a book that is not there does
;; not end with an empty file.
(element set
  (cond ((not %set-book%) (division))
        ((node-list-empty? (set-book))
         (error (string-append "%set-book%: no book of this document has the ID " %set-book%)))
        (else (process-node-list (set-book)))))
(element book (division))

(define (division)
  (let* ((nd (current-node))
         (front (children-in nd %division-front%))
         (body (children-except nd %division-front%)))
    (sosofo-append
      (if (titlepage-wanted? nd)
          (pages-for "i" (empty-sosofo) (sosofo-append (set-over nd) (titlepage nd))
                     (let ((shown (titlepage-candidates nd)))
                       (or (node-list-empty? shown) (holds-empty? shown)))
                     ;; (the pages of a book begin at i, of each book of a set)
                     %page-numbers-begin-with-text%
                     %titlepage-n-columns%)
          (empty-sosofo))
      (if (contents-wanted? nd)
          (pages-for "i" (empty-sosofo) (contents nd) #f
                     (and %page-numbers-begin-with-text% (not (titlepage-wanted? nd)))
                     1)
          (empty-sosofo))
      (lists-of-titles nd)
      (if (and (equal? (gi nd) "book") (not %component-pages%))
          (pages-for "1" (running-head nd) (process-node-list body) (open-end? body))
          (process-node-list body)))))

;; A book that is set alone says, over its own title, the set it is a
;; book of: the title of the set, shown again. (A line the stylesheet
;; writes, so it is made in a mode, of the set's title.)
(define (set-over nd)
  (let ((set (parent nd)))
    (if (and %set-book%
             (equal? (gi nd) "book")
             (equal? (gi set) "set")
             (not (node-list-empty? (title-of set))))
        (with-mode set-over (process-node-list (title-of set)))
        (empty-sosofo))))

(mode set-over
  (element title
    (make paragraph
      font-family-name: %title-font-family%
      font-weight: 'medium
      font-size: (HSIZE 3)
      line-spacing: (leading (HSIZE 3))
      quadding: %division-title-quadding%
      start-indent: 0pt
      space-after: (HSIZE 3)
      (with-mode again (process-node-list (children (current-node)))))))

;; ------------------------------------------------- a part and a reference

(element part (part))
(element reference (part))

;; Has this part a page of its own before its chapters -- for its title,
;; its contents or its introduction?
(define (part-page? nd)
  (and (own-pages? nd)
       (or (titlepage-wanted? nd)
           (contents-wanted? nd)
           (not (node-list-empty? (children-in nd '("partintro")))))
       #t))

;; Where components have pages of their own a part has a page for its
;; title, with its introduction and its contents on it or on the pages
;; behind it, as the parameters say; else it is a heading in the flow.
(define (part)
  (let* ((nd (current-node))
         (front '("title" "subtitle" "titleabbrev" "info" "partintro"))
         (intro (children-in nd '("partintro")))
         (toc? (contents-wanted? nd))
         (toc-here? (and toc? (contents-on-titlepage? nd)))
         (page? (part-page? nd)))
    (if (own-pages? nd)
        (sosofo-append
          (if page?
              (pages-for "1" (empty-sosofo)
                (sosofo-append
                  (if (titlepage-wanted? nd) (titlepage nd) (empty-sosofo))
                  (if toc-here? (contents nd) (empty-sosofo))
                  (if %generate-partintro-on-titlepage%
                      (process-node-list intro)
                      (empty-sosofo))
                  (if (and toc? (not toc-here?))
                      (make display-group break-before: 'page (contents nd))
                      (empty-sosofo))
                  (if (or %generate-partintro-on-titlepage% (node-list-empty? intro))
                      (empty-sosofo)
                      (make display-group break-before: 'page (process-node-list intro))))
                (or (holds-empty? (titlepage-candidates nd))
                    (holds-empty? intro)
                    (and (node-list-empty? (titlepage-candidates nd)) (node-list-empty? intro)))
                #f
                %titlepage-n-columns%)
              (empty-sosofo))
          (process-node-list (children-except nd front)))
        (make display-group
          space-before: (* 2 %block-sep%)
          (if (titlepage-wanted? nd) (titlepage nd) (empty-sosofo))
          (process-node-list (children-except nd '("title" "subtitle" "titleabbrev" "info")))))))

(element partintro
  (make display-group
    space-before: (* 2 %block-sep%)
    (process-children)))

;; ----------------------------------------------------------- components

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

;; A component: its pages, its children, and behind them the notes its
;; text refers to.
(define (component)
  (let ((nd (current-node)))
    (component-pages nd
      (sosofo-append
        (if (or (equal? (gi nd) "refentry") (node-list-empty? (title-of nd)))
            (with-mode heading (process-node-list nd))
            (empty-sosofo))
        (cond ((equal? (gi nd) "article")
               (sosofo-append
                 (article-head nd)
                 (process-node-list (children-except nd %division-front%))))
              ;; an index: its heading across the page, what it holds --
              ;; or, where it holds no entries, what is made of the index
              ;; terms -- in columns under it
              ((member (gi nd) '("index" "setindex"))
               (sosofo-append
                 (process-node-list (children-in nd %division-front%))
                 (in-index-columns
                   (sosofo-append
                     (process-node-list (children-except nd %division-front%))
                     (if (index-made? nd)
                         (with-mode index-made (process-node-list nd))
                         (empty-sosofo))))))
              (else (process-children)))
        (notes-of nd)))))

;; What stands at the head of an article: its title and what of its info
;; its list names, its contents under them or on a page of their own --
;; and the whole on a page of its own where that is wanted.
(define (article-head nd)
  (let ((toc? (contents-wanted? nd))
        (head (if (titlepage-wanted? nd)
                  (titlepage nd)
                  (process-node-list (chosen (titlepage-candidates nd) '("title" "subtitle"))))))
    (sosofo-append
      (if %generate-article-titlepage-on-separate-page%
          (make display-group
            break-after: 'page
            head
            (if (and toc? (contents-on-titlepage? nd)) (contents nd) (empty-sosofo)))
          (sosofo-append
            head
            (if (and toc? (contents-on-titlepage? nd)) (contents nd) (empty-sosofo))))
      (if (and toc? (not (contents-on-titlepage? nd)))
          (make display-group
            break-before: 'page
            break-after: 'page
            (contents nd))
          (empty-sosofo)))))

;; The heading the stylesheet writes for an element: in a mode, as every
;; line it writes (see lib.dsl).
(mode heading
  (default
    (let ((nd (current-node)))
      (cond ((equal? (gi nd) "refentry") (refentry-heading nd))
            ((equal? (gi nd) "refnamediv") (refnamediv-heading nd))
            ((equal? (gi nd) "revhistory")
             (make paragraph
               font-weight: 'bold
               keep-with-next?: #t
               (literal (gentext "revhistory" nd))))
            (else (untitled-heading nd))))))

;; A component the document gives no title -- a glossary, an index, a
;; bibliography, a dedication -- has the word for it as its heading. (A
;; chapter must have one; a preface without is a preface without.)
(define (untitled-heading nd)
  (if (named? nd '("glossary" "bibliography" "index" "setindex" "colophon" "toc" "acknowledgements"))
      (component-heading (literal (element-word nd)))
      (empty-sosofo)))

;; ------------------------------------------------------------------- info

;; The info of a set, a book, an article, a part is set, each child by its
;; own rule; of anything else only the title and the subtitle are -- what
;; else a chapter's or a section's info says is about the text and not of
;; it.
(element info
  (let ((owner (parent (current-node))))
    (if (named? owner '("set" "book" "article" "part" "reference"))
        (process-children)
        (process-node-list (children-in (current-node) '("title" "subtitle"))))))

;; What of an info is for programs and for a library's catalogue.
(element (info keywordset) (empty-sosofo))
(element (info subjectset) (empty-sosofo))
(element (info itermset) (empty-sosofo))
(element (info titleabbrev) (empty-sosofo))
(element (info cover) (empty-sosofo))
(element (info extendedlink) (empty-sosofo))
(element (info meta) (empty-sosofo))
(element (info biblioid) (empty-sosofo))

;; A line of a title page: who wrote the book, who published it, when.
(define (titlepage-line size content)
  (make paragraph
    font-family-name: %title-font-family%
    font-size: size
    line-spacing: (leading size)
    quadding: (if (on-recto? (current-node)) 'center 'start)
    space-before: (if (on-recto? (current-node)) (* 2 %block-sep%) %para-sep%)
    content))

;; Elements that are a line of their own in an info and a piece of text
;; in a paragraph.
(define (line-or-inline size)
  (if (set-in-line? (current-node))
      (make sequence (process-children))
      (titlepage-line size (process-children))))

(element author (line-or-inline (HSIZE 2)))
(element editor (line-or-inline (HSIZE 2)))
(element othercredit (line-or-inline (HSIZE 1)))
(element collab (line-or-inline (HSIZE 1)))
(element (info orgname) (titlepage-line (HSIZE 2) (process-children)))
(element (info org) (titlepage-line (HSIZE 2) (process-children)))
(element (info pubdate) (titlepage-line %bf-size% (process-children)))
(element (info date) (titlepage-line %bf-size% (process-children)))
(element (info edition) (titlepage-line %bf-size% (process-children)))
(element (info releaseinfo) (titlepage-line %bf-size% (process-children)))
(element (info publishername) (titlepage-line %bf-size% (process-children)))
(element (info bibliomisc) (titlepage-line %bf-size% (process-children)))
(element (info volumenum) (titlepage-line %bf-size% (process-children)))

(element authorgroup
  (if (set-in-line? (current-node))
      (make sequence (process-children))
      (make display-group (process-children))))

;; "Copyright (c) 2026 the holder".
(element copyright
  (if (set-in-line? (current-node))
      (make sequence
        (literal (gentext "copyright") " \U-00A9; ")
        (process-children))
      (titlepage-line %bf-size%
        (sosofo-append
          (literal (gentext "copyright") " \U-00A9; ")
          (process-children)))))

(element (copyright year)
  (make sequence
    (process-children)
    (literal (if (equal? (gi (next-element (current-node))) "year") ", " " "))))

(element (copyright holder)
  (make sequence
    (process-children)
    (literal (if (node-list-empty? (next-element (current-node))) "" ", "))))

(element legalnotice
  (make display-group
    font-size: (* %bf-size% %smaller-size-factor%)
    line-spacing: (leading (* %bf-size% %smaller-size-factor%))
    space-before: %block-sep%
    (process-children)))

(element abstract
  (make display-group
    space-before: %block-sep%
    space-after: %block-sep%
    start-indent: (+ (inherited-start-indent) %blockquote-start-indent%)
    end-indent: %blockquote-end-indent%
    (process-children)))

(element revhistory
  (make display-group
    space-before: %block-sep%
    (if (node-list-empty? (title-of (current-node)))
        (with-mode heading (process-node-list (current-node)))
        (empty-sosofo))
    (process-children)))

(element revision
  (make display-group
    space-before: %para-sep%
    (process-children)))

;; What a revision changed: a word about it, or blocks.
(element revremark
  (if (set-in-line? (current-node))
      (make sequence (process-children))
      (make paragraph (process-children))))

(element revdescription
  (make display-group
    start-indent: (+ (inherited-start-indent) 1em)
    (process-children)))

;; What a document is filed under is on no page.
(element keywordset (empty-sosofo))
(element keyword (plain))
(element subjectset (empty-sosofo))
(element subject (empty-sosofo))
(element subjectterm (plain))

(element (revision revnumber)
  (make paragraph
    font-weight: 'bold
    keep-with-next?: #t
    (literal (gentext "revision") " ")
    (process-children)))

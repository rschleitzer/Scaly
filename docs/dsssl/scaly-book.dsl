<!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN">
<style-sheet>
<style-specification>
<style-specification-body>

;; The specification as a book on the web, set by the Scaly DSSSL engine:
;;
;;   dazzle -t sgml -d dsssl/scaly-book.dsl scaly-spec.xml   (docs/html.sh)
;;
;; writes one page per chapter and appendix, named by its id plus .htm (the addresses the
;; DocBook stylesheets gave them, which the tour and the site link to),
;; index.html, the title page with the contents, and searchindex.js, the text
;; of every section for the search. Every page has the contents in a sidebar,
;; a bar on top (contents, theme, search, the tour, the PDF) and the chapters
;; before and after it. The look is book.css, the behaviour book.js -- the
;; theme, the sidebar, the search, copying a listing and colouring Scaly in it
;; with the words of words.js, which ./mkp generates from scaly.sgm, and
;; running it in the page where runnable.js (docs/runnable.py) says it runs --,
;; theme.js sets the theme before the page is drawn. docs/html.sh puts them
;; beside the pages.
;;
;; The same sheet sets a companion book -- one whose info holds an abstract,
;; as Machine Learning with Scaly (docs/scaly-ml.xml, docs/ml.sh): the
;; abstract is its lead, its bar links to its other language, its PDF, the
;; playground and the language, and a book in another language (xml:lang="de") has its
;; words in that language and its files named with it (field.de.htm,
;; index.de.html, searchindex.de.js), so that both stand in one directory.

(declare-flow-object-class element
  "UNREGISTERED::James Clark//Flow Object Class::element")
(declare-flow-object-class empty-element
  "UNREGISTERED::James Clark//Flow Object Class::empty-element")
(declare-flow-object-class document-type
  "UNREGISTERED::James Clark//Flow Object Class::document-type")
(declare-flow-object-class entity
  "UNREGISTERED::James Clark//Flow Object Class::entity")
(declare-flow-object-class formatting-instruction
  "UNREGISTERED::James Clark//Flow Object Class::formatting-instruction")

;; the book: its root element, its language, its title
(define (book-node)
  (let loop ((n (current-node)))
    (if (equal? (gi n) "book") n (loop (parent n)))))

(define (book-lang)
  (let ((l (attribute-string "xml:lang" (book-node))))
    (if l l "en")))

(define (book-title) (data (select-elements (children (book-node)) "title")))

;; the abstract of a companion book, or an empty node list
(define (book-abstract)
  (select-elements (children (select-elements (children (book-node)) "info")) "abstract"))

(define (companion?) (not (node-list-empty? (book-abstract))))

;; what a file's name carries for the book's language: nothing in English
(define (suffix-of lang) (if (equal? lang "en") "" (string-append "." lang)))
(define (suffix) (suffix-of (book-lang)))

;; the words of the pages in the book's language
(define %words-de%
  '(("Chapter" . "Kapitel") ("Appendix" . "Anhang") ("Part" . "Teil") ("Appendices" . "Anhänge")
    ("Contents" . "Inhalt") ("Previous" . "Zurück") ("Next" . "Weiter") ("Theme" . "Farben")
    ("Search (S)" . "Suchen (S)") ("Search the book" . "Im Buch suchen") ("Start reading" . "Lesen")
    ("Note" . "Hinweis") ("Try it" . "Ausprobieren") ("Show the sections" . "Abschnitte zeigen")
    ("Elsewhere" . "Anderswo") ("Chapters" . "Kapitel") ("The playground" . "Der Playground")
    ("The PDF" . "Das PDF")
    ("The language" . "Die Sprache") ("other-language" . "English")))

(define (word en)
  (if (equal? (book-lang) "de")
      (let ((p (assoc en %words-de%))) (if p (cdr p) en))
      (if (equal? en "other-language") "Deutsch" en)))
(define %fonts%
  "https://fonts.googleapis.com/css2?family=DM+Sans:ital,opsz,wght@0,9..40,300;0,9..40,400;0,9..40,500;0,9..40,600;1,9..40,400&#38;family=JetBrains+Mono:wght@400;500&#38;display=swap")

;; ---------------------------------------------------------------- helpers

(define (node-list->items nl)
  (if (node-list-empty? nl)
      '()
      (cons (node-list-first nl) (node-list->items (node-list-rest nl)))))

(define (sosofo-map f items)
  (let loop ((rest items) (out (empty-sosofo)))
    (if (null? rest)
        out
        (loop (cdr rest) (sosofo-append out (f (car rest)))))))

;; A "part" below is what has a page of its own: a chapter or an appendix. What
;; DocBook calls a part element -- "Part I", a group of chapters -- is a DIVISION
;; here: it has no page, it is a heading in the contents, and its chapters
;; are counted on through the book (Chapter 3 is the third chapter of the
;; book, whichever division it stands in).
(define (part? nd)
  (or (equal? (gi nd) "chapter") (equal? (gi nd) "appendix")))

(define (division? nd) (equal? (gi nd) "part"))

;; every part in reading order: the book's own and those of its divisions
(define (parts-of book)
  (apply append
         (map (lambda (n)
                (cond ((part? n) (list n))
                      ((division? n) (node-list->items (node-list-filter part? (children n))))
                      (else '())))
              (node-list->items (children book)))))

;; the division a part stands in, or #f
(define (division-of part)
  (let ((p (parent part)))
    (if (division? p) p #f)))

(define (same-division? a b)
  (if a (and b (node-list=? a b)) (not b)))

(define (division-number d)
  (list-ref '("I" "II" "III" "IV" "V" "VI" "VII" "VIII" "IX" "X") (- (element-number d) 1)))

;; the heading before a part in the contents where a division begins -- and
;; "Appendices" where the appendices follow a division
(define (division-heading part prev)
  (let ((d (division-of part))
        (pd (if prev (division-of prev) #f)))
    (cond ((same-division? d pd) (empty-sosofo))
          (d (make element gi: "li" attributes: '(("class" "division"))
               (make element gi: "span" attributes: '(("class" "division-label"))
                 (literal (string-append (word "Part") " " (division-number d))))
               (literal (title-text d))))
          ((equal? (gi part) "appendix")
           (make element gi: "li" attributes: '(("class" "division"))
             (literal (word "Appendices"))))
          (else (empty-sosofo)))))

;; f of every part, the division headings between them
(define (with-divisions f parts)
  (let loop ((rest parts) (prev #f) (out (empty-sosofo)))
    (if (null? rest)
        out
        (loop (cdr rest) (car rest)
              (sosofo-append out (division-heading (car rest) prev) (f (car rest)))))))

(define (sections-of nd)
  (node-list->items (select-elements (children nd) "section")))

(define (part-of nd)
  (if (part? nd) nd (part-of (parent nd))))

(define (title-node nd)
  (select-elements (children nd) "title"))

(define (title-text nd)
  (let ((t (title-node nd)))
    (if (node-list-empty? t) (data nd) (data t))))

;; a chapter's number, an appendix's letter -- counted through the book
(define (part-number part)
  (if (equal? (gi part) "chapter")
      (number->string (element-number part))
      (list-ref '("A" "B" "C" "D" "E" "F" "G" "H") (- (element-number part) 1))))

(define (part-label part)
  (if (equal? (gi part) "chapter")
      (string-append (word "Chapter") " " (part-number part))
      (string-append (word "Appendix") " " (part-number part))))

;; "3.2.1": the part's number and the section's place in each section above it
(define (section-number nd)
  (if (part? nd)
      (part-number nd)
      (string-append (section-number (parent nd)) "." (number->string (child-number nd)))))

(define (file-of part) (string-append (id part) (suffix) ".htm"))

(define (index-file) (string-append "index" (suffix) ".html"))

;; an element's anchor: its id, else its number (a few sections have none)
(define (anchor nd)
  (or (id nd) (string-append "s" (section-number nd))))

;; where a link from `from' to `target' goes: the target's page, its anchor
;; unless it is the page itself, no file where it is the same page
(define (href-to target from)
  (let ((part (part-of target)))
    (cond ((node-list=? target part) (file-of part))
          ((node-list=? part (part-of from)) (string-append "#" (anchor target)))
          (else (string-append (file-of part) "#" (anchor target))))))

;; ------------------------------------------------------------ the pages

(define (head-of title)
  (sosofo-append
    (make empty-element gi: "meta" attributes: '(("charset" "utf-8")))
    (make empty-element gi: "meta"
          attributes: '(("name" "viewport") ("content" "width=device-width, initial-scale=1")))
    (make element gi: "title" (literal title))
    (make empty-element gi: "meta" attributes: '(("name" "color-scheme") ("content" "light dark")))
    (make empty-element gi: "link" attributes: '(("rel" "preconnect") ("href" "https://fonts.googleapis.com")))
    (make empty-element gi: "link"
          attributes: '(("rel" "preconnect") ("href" "https://fonts.gstatic.com") ("crossorigin" "")))
    (make empty-element gi: "link" attributes: (list (list "rel" "stylesheet") (list "href" %fonts%)))
    (make empty-element gi: "link" attributes: '(("rel" "stylesheet") ("href" "book.css")))
    (make empty-element gi: "link" attributes: '(("rel" "icon") ("href" "../favicon.svg") ("type" "image/svg+xml")))
    (make empty-element gi: "link" attributes: '(("rel" "icon") ("href" "../favicon.ico") ("sizes" "16x16 32x32")))
    (make empty-element gi: "link" attributes: '(("rel" "apple-touch-icon") ("href" "../apple-touch-icon.png")))
    (make element gi: "script" attributes: '(("src" "theme.js")) (empty-sosofo))
    (make element gi: "script" attributes: '(("src" "words.js") ("defer" "defer")) (empty-sosofo))
    (make element gi: "script" attributes: (list (list "src" (string-append "searchindex" (suffix) ".js")) (list "defer" "defer")) (empty-sosofo))
    (make element gi: "script" attributes: '(("src" "runnable.js") ("defer" "defer")) (empty-sosofo))
    (make element gi: "script" attributes: '(("src" "runnable.js") ("defer" "defer")) (empty-sosofo))
    (make element gi: "script" attributes: '(("src" "book.js") ("defer" "defer")) (empty-sosofo))))

(define (icon path)
  (make element gi: "svg"
        attributes: '(("viewBox" "0 0 24 24") ("width" "20") ("height" "20") ("aria-hidden" "true"))
    (make element gi: "path" attributes: (list (list "d" path)) (empty-sosofo))))

(define %icon-menu% "M3 6h18M3 12h18M3 18h18")
(define %icon-theme% "M12 3a9 9 0 1 0 9 9 7 7 0 0 1-9-9z")
(define %icon-search% "M10.5 3a7.5 7.5 0 1 0 4.6 13.4l4.7 4.7 1.4-1.4-4.7-4.7A7.5 7.5 0 0 0 10.5 3zm0 2a5.5 5.5 0 1 1 0 11 5.5 5.5 0 0 1 0-11z")

(define (button id label path)
  (make element gi: "button"
        attributes: (list (list "id" id) (list "class" "icon") (list "type" "button")
                          (list "aria-label" label) (list "title" label))
    (icon path)))

;; the PDF of a companion book, in its language (docs/ml-pdf.sh)
(define (companion-pdf) (string-append "scaly-ml" (suffix) ".pdf"))

;; other: the same page in the book's other language, for a companion book
(define (topbar other)
  (make element gi: "header" attributes: '(("class" "topbar"))
    (make element gi: "div" attributes: '(("class" "topbar-tools"))
      (button "toggle-sidebar" (word "Contents") %icon-menu%)
      (button "toggle-theme" (word "Theme") %icon-theme%)
      (button "toggle-search" (word "Search (S)") %icon-search%))
    (make element gi: "a" attributes: (list (list "class" "topbar-title") (list "href" (index-file)))
      (literal (book-title)))
    (make element gi: "nav" attributes: (list (list "class" "topbar-links") (list "aria-label" (word "Elsewhere")))
      (if (companion?)
          (sosofo-append
            (make element gi: "a" attributes: (list (list "href" other)) (literal (word "other-language")))
            (make element gi: "a" attributes: (list (list "href" (companion-pdf))) (literal "PDF"))
            (make element gi: "a" attributes: '(("href" "../play/")) (literal (word "The playground")))
            (make element gi: "a" attributes: '(("href" "../lang/")) (literal (word "The language"))))
          (sosofo-append
            (make element gi: "a" attributes: '(("href" "../play/tour.html")) (literal "Tour"))
            (make element gi: "a" attributes: '(("href" "scaly-spec.pdf")) (literal "PDF"))))
      (make element gi: "a" attributes: '(("href" "https://github.com/rschleitzer/Scaly")) (literal "GitHub"))
      (make element gi: "a" attributes: '(("href" "../")) (literal "scaly.io")))))

(define (search-panel)
  (make element gi: "div" attributes: '(("class" "search") ("id" "search") ("hidden" "hidden"))
    (make empty-element gi: "input"
          attributes: (list (list "type" "search") (list "id" "search-input") (list "placeholder" (word "Search the book"))
                            (list "aria-label" (word "Search the book")) (list "autocomplete" "off") (list "spellcheck" "false")))
    (make element gi: "p" attributes: '(("class" "search-summary") ("id" "search-summary")) (empty-sosofo))
    (make element gi: "ol" attributes: '(("class" "search-results") ("id" "search-results")) (empty-sosofo))))

;; the contents: every part, its sections below it (book.js opens the
;; current part's and lets the reader open the others)
(define (toc-section sec)
  (make element gi: "li"
    (make element gi: "a" attributes: (list (list "href" (string-append (file-of (part-of sec)) "#" (anchor sec))))
      (make element gi: "span" attributes: '(("class" "num")) (literal (section-number sec)))
      (literal (title-text sec)))))

(define (toc-part part current)
  (let ((here (and current (node-list=? part current)))
        (secs (sections-of part)))
    (make element gi: "li"
          attributes: (list (list "class" (if here "part current open" "part")))
      (make element gi: "div" attributes: '(("class" "part-row"))
        (make element gi: "a"
              attributes: (if here
                              (list (list "href" (file-of part)) (list "aria-current" "page"))
                              (list (list "href" (file-of part))))
          (make element gi: "span" attributes: '(("class" "num")) (literal (string-append (part-number part) ".")))
          (literal (title-text part)))
        (if (null? secs)
            (empty-sosofo)
            (make element gi: "button"
                  attributes: (list (list "class" "fold") (list "type" "button") (list "aria-label" (word "Show the sections")))
              (empty-sosofo))))
      (if (null? secs)
          (empty-sosofo)
          (make element gi: "ol" attributes: '(("class" "sections"))
            (sosofo-map toc-section secs))))))

(define (sidebar parts current)
  (make element gi: "nav" attributes: (list (list "class" "sidebar") (list "id" "sidebar") (list "aria-label" (word "Contents")))
    (make element gi: "a" attributes: (list (list "class" "sidebar-title") (list "href" (index-file)))
      (literal (book-title)))
    (make element gi: "ol" attributes: '(("class" "toc"))
      (with-divisions (lambda (p) (toc-part p current)) parts))))

(define (pager-link part rel)
  (if part
      (make element gi: "a"
            attributes: (list (list "class" rel) (list "rel" rel) (list "href" (file-of part)))
        (make element gi: "span" attributes: '(("class" "pager-label"))
          (literal (word (if (equal? rel "prev") "Previous" "Next"))))
        (make element gi: "span" attributes: '(("class" "pager-title"))
          (literal (title-text part))))
      (make element gi: "span" attributes: (list (list "class" rel)) (empty-sosofo))))

(define (page file title parts current prev next body)
  (make entity system-id: file
    (make document-type name: "html")
    (make element gi: "html" attributes: (list (list "lang" (book-lang)))
      (make element gi: "head" (head-of title))
      (make element gi: "body"
        (sidebar parts current)
        (make element gi: "div" attributes: '(("class" "scrim") ("id" "scrim")) (empty-sosofo))
        (make element gi: "div" attributes: '(("class" "page"))
          (topbar (other-file file))
          (search-panel)
          (make element gi: "main" attributes: '(("class" "content") ("id" "content"))
            (make element gi: "article" body)
            (make element gi: "nav" attributes: (list (list "class" "pager") (list "aria-label" (word "Chapters")))
              (pager-link prev "prev")
              (pager-link next "next"))))))))

;; a page's file in the book's other language (English and German):
;; field.htm and field.de.htm
(define (other-file file)
  (let* ((len (string-length file))
         (dot (let loop ((i (- len 1))) (if (char=? (string-ref file i) #\.) i (loop (- i 1))))))
    (if (equal? (book-lang) "en")
        (string-append (substring file 0 dot) ".de" (substring file dot len))
        (string-append (substring file 0 (- dot 3)) (substring file dot len)))))

(define (part-page part parts prev next)
  (page (file-of part)
        (string-append (title-text part) " - " (book-title))
        parts part prev next
        (sosofo-append
          (make element gi: "p" attributes: '(("class" "part-label")) (literal (part-label part)))
          (make element gi: "h1" attributes: (list (list "id" (id part)))
            (process-node-list (children (title-node part))))
          (process-node-list
            (node-list-filter (lambda (n) (not (equal? (gi n) "title"))) (children part))))))

(define (pages parts)
  (let loop ((rest parts) (prev #f) (out (empty-sosofo)))
    (if (null? rest)
        out
        (loop (cdr rest) (car rest)
              (sosofo-append out
                (part-page (car rest) parts prev (if (null? (cdr rest)) #f (car (cdr rest)))))))))

(define (index-page book parts)
  (page (index-file) (book-title) parts #f #f (car parts)
    (sosofo-append
      (make element gi: "div" attributes: '(("class" "title-page"))
        (make element gi: "h1" (literal (book-title)))
        (if (companion?)
            (make element gi: "div" attributes: '(("class" "lead"))
              (process-node-list (children (book-abstract))))
            (make element gi: "p" attributes: '(("class" "lead"))
              (literal "The language in three parts: a first program, how a program scales, and the reference
of what a program says and what it means, down to the grammar.")))
        (make element gi: "p" attributes: '(("class" "actions"))
          (make element gi: "a" attributes: (list (list "class" "button primary") (list "href" (file-of (car parts))))
            (literal (word "Start reading")))
          (if (companion?)
              (make element gi: "a" attributes: (list (list "class" "button") (list "href" (companion-pdf)))
                (literal (word "The PDF")))
              (sosofo-append
                (make element gi: "a" attributes: '(("class" "button") ("href" "../play/tour.html"))
                  (literal "Take the tour in the browser"))
                (make element gi: "a" attributes: '(("class" "button") ("href" "scaly-spec.pdf"))
                  (literal "The PDF"))))))
      (make element gi: "h2" attributes: '(("id" "contents")) (literal (word "Contents")))
      (make element gi: "ol" attributes: '(("class" "contents"))
        (with-divisions
          (lambda (part)
            (make element gi: "li"
              (make element gi: "a" attributes: (list (list "href" (file-of part)))
                (make element gi: "span" attributes: '(("class" "num")) (literal (part-number part)))
                (literal (title-text part)))
              (let ((secs (sections-of part)))
                (if (null? secs)
                    (empty-sosofo)
                    (make element gi: "ol" (sosofo-map toc-section secs))))))
          parts)))))

;; ------------------------------------------------------------ the search
;; searchindex.js: one entry per part and section -- page, anchor, number,
;; title and the text of the element without its sections -- as a JavaScript
;; array literal

(define (js-chars chars space out)
  (cond ((null? chars) (reverse out))
        ((or (char=? (car chars) #\space)
             (char=? (car chars) #\line-feed) (char=? (car chars) #\carriage-return))
         (js-chars (cdr chars) #t out))
        (else
         (let ((out (if (and space (not (null? out))) (cons #\space out) out))
               (c (car chars)))
           (js-chars (cdr chars) #f
                     (cond ((char=? c #\") (cons #\" (cons #\\ out)))
                           ((char=? c #\\) (cons #\\ (cons #\\ out)))
                           (else (cons c out))))))))

(define (js-string s)
  (string-append "\"" (list->string (js-chars (string->list s) #f '())) "\""))

;; the text of a node as a reader sees it: an index term is in the
;; document for the index of the printed book and says nothing where it
;; stands
(define (shown-text n)
  (cond ((equal? (gi n) "indexterm") "")
        ((node-list-empty? (select-elements (descendants n) "indexterm")) (data n))
        (else (apply string-append (map shown-text (node-list->items (children n)))))))

;; the text of an element without its title and its sections, a space
;; between its children (a paragraph does not run into the next)
(define (own-text nd)
  (apply string-append
         (map (lambda (n) (string-append (shown-text n) " "))
              (node-list->items
                (node-list-filter
                  (lambda (n) (not (or (equal? (gi n) "section") (equal? (gi n) "title"))))
                  (children nd))))))

(define (search-entry nd)
  (let ((part (part-of nd)))
    (string-append
      "[" (js-string (file-of part))
      "," (js-string (if (node-list=? nd part) "" (anchor nd)))
      "," (js-string (section-number nd))
      "," (js-string (title-text nd))
      "," (js-string (own-text nd))
      "],
")))

(define (search-entries nd)
  (apply string-append
         (cons (search-entry nd)
               (map search-entries (sections-of nd)))))

(define (search-index parts)
  (make entity system-id: (string-append "searchindex" (suffix) ".js")
    (make formatting-instruction
      data: (string-append
              "// searchindex.js - written by docs/dsssl/scaly-book.dsl: page, anchor, number,
// title and text of every part and section of the book
window.SEARCH_INDEX = [
"
              (apply string-append (map search-entries parts))
              "];
"))))

;; ------------------------------------------------------------ the rules

(root (process-children))

(element book
  (let ((parts (parts-of (current-node))))
    (sosofo-append
      (index-page (current-node) parts)
      (pages parts)
      (search-index parts))))

(element title (empty-sosofo))

(define (heading-level nd)
  (if (part? (parent nd)) 2 (+ 1 (heading-level (parent nd)))))

(element section
  (let ((level (min 6 (heading-level (current-node)))))
    (make element gi: "section" attributes: (list (list "id" (anchor (current-node))))
      (make element gi: (string-append "h" (number->string level))
        (make element gi: "a" attributes: (list (list "class" "header") (list "href" (string-append "#" (anchor (current-node)))))
          (process-node-list (children (title-node (current-node))))))
      (process-children))))

(element para (make element gi: "p" (process-children)))

(element programlisting
  (make element gi: "pre"
        attributes: (list (list "class" (if (equal? (attribute-string "role") "fragment")
                                            "listing fragment"
                                            "listing")))
    (make element gi: "code" (process-children))))

(element screen
  (make element gi: "pre" attributes: '(("class" "screen"))
    (make element gi: "code" (process-children))))

(define (inline-code class)
  (make element gi: "code" attributes: (list (list "class" class)) (process-children)))

(element literal (make element gi: "code" (process-children)))
(element code (make element gi: "code" (process-children)))
(element filename (inline-code "filename"))
(element command (inline-code "command"))
(element userinput (inline-code "userinput"))
(element envar (inline-code "envar"))
(element option (inline-code "option"))
(element computeroutput (inline-code "computeroutput"))
(element errortext (inline-code "errortext"))
(element emphasis
  (if (equal? (attribute-string "role") "bold")
      (make element gi: "strong" (process-children))
      (make element gi: "em" (process-children))))
(element quote (make element gi: "q" (process-children)))
(element keycap (make element gi: "kbd" (process-children)))
(element replaceable (make element gi: "var" (process-children)))
(element guilabel (make element gi: "span" attributes: '(("class" "gui")) (process-children)))
(element guimenu (make element gi: "span" attributes: '(("class" "gui")) (process-children)))
(element guimenuitem (make element gi: "span" attributes: '(("class" "gui")) (process-children)))
(element guibutton (make element gi: "span" attributes: '(("class" "gui")) (process-children)))
(element application (make element gi: "span" attributes: '(("class" "application")) (process-children)))

(element itemizedlist (make element gi: "ul" (process-children)))
(element orderedlist (make element gi: "ol" (process-children)))
(element listitem
  (if (equal? (gi (parent (current-node))) "varlistentry")
      (make element gi: "dd" (process-children))
      (make element gi: "li" (process-children))))
(element variablelist (make element gi: "dl" (process-children)))
(element varlistentry (process-children))
(element term (make element gi: "dt" (process-children)))

(element informaltable
  (make element gi: "div" attributes: '(("class" "table-wrap"))
    (make element gi: "table" (process-children))))
(element tgroup (process-children))
(element colspec (empty-sosofo))
(element thead (make element gi: "thead" (process-children)))
(element tbody (make element gi: "tbody" (process-children)))
(element row (make element gi: "tr" (process-children)))
(element entry
  (if (equal? (gi (parent (parent (current-node)))) "thead")
      (make element gi: "th" (process-children))
      (make element gi: "td" (process-children))))

(element note
  (make element gi: "aside" attributes: '(("class" "note"))
    (make element gi: "p" attributes: '(("class" "note-title")) (literal (word "Note")))
    (process-children)))

;; a box beside the text: role="tryit" sends the reader to a page to try
;; what the text says (a link in it opens the page as the text needs it)
(element sidebar
  (make element gi: "aside" attributes: (list (list "class" (if (equal? (attribute-string "role") "tryit") "tryit" "sidebar-box")))
    (make element gi: "p" attributes: '(("class" "note-title"))
      (if (equal? (attribute-string "role") "tryit")
          (literal (word "Try it"))
          (process-node-list (children (title-node (current-node))))))
    (if (and (equal? (attribute-string "role") "tryit") (not (node-list-empty? (title-node (current-node)))))
        (make element gi: "p" attributes: '(("class" "tryit-title"))
          (process-node-list (children (title-node (current-node)))))
        (empty-sosofo))
    (process-children)))

;; a formula with a picture beside it (informalfigure role="beside"), a
;; picture of its own (an informalfigure without a role), and a picture: a
;; mediaobject's image (docs/figures.py draws the book's, into fig/ beside
;; the pages), its alt the text of the mediaobject's alt; a drawing (.svg)
;; as an object
(element informalfigure
  (let ((image (select-elements (descendants (current-node)) "imagedata")))
    (if (equal? (attribute-string "role") "beside")
        (make element gi: "div" attributes: '(("class" "beside")) (process-children))
        (if (node-list-empty? image)
            (process-children)
            ;; a picture of its own, as wide as the text: a click opens it
            ;; at full size
            (make element gi: "div" attributes: '(("class" "figure"))
              (make element gi: "a"
                    attributes: (list (list "href" (attribute-string "fileref" (node-list-first image))))
                (process-children)))))))

(element mediaobject
  (let* ((image (select-elements (descendants (current-node)) "imagedata"))
         (alt (select-elements (children (current-node)) "alt"))
         (text (if (node-list-empty? alt) "" (data alt)))
         (ref (if (node-list-empty? image) "" (attribute-string "fileref" (node-list-first image))))
         (n (string-length ref)))
    (cond ((node-list-empty? image) (empty-sosofo))
          ;; a drawing (SVG): an object, not an img -- only an object may
          ;; load the formula font its letters ask for (fonts/ beside the
          ;; pages); its alt is its content and its label
          ((and (> n 4) (equal? (substring ref (- n 4) n) ".svg"))
           (make element gi: "object"
                 attributes: (list (list "type" "image/svg+xml") (list "data" ref)
                                   (list "role" "img") (list "aria-label" text))
             (literal text)))
          (else
           (make empty-element gi: "img"
                 attributes: (list (list "src" ref) (list "alt" text) (list "loading" "lazy")))))))

;; a formula on a line of its own, and its text
(element informalequation
  (make element gi: "div" attributes: '(("class" "equation")) (process-children)))
(element mathphrase (make element gi: "span" attributes: '(("class" "math")) (process-children)))

;; MathML (mml:math and what it holds, docbook.dtd): every element handed on
;; to the page without its prefix, with the attributes it has, which the
;; browser then sets -- a formula on a line of its own (in an equation or an
;; informalequation) as a block. Every other element without a rule of its
;; own: its children, as before.
(define %mml-attributes%
  '("display" "mathvariant" "stretchy" "form" "fence" "separator" "lspace" "rspace"
    "largeop" "movablelimits" "accent" "accentunder" "linethickness" "width" "height"
    "depth" "columnalign" "rowspacing" "columnspacing" "displaystyle" "scriptlevel"))

(define (mml-attributes nd)
  (let loop ((names %mml-attributes%) (out '()))
    (if (null? names)
        (reverse out)
        (let ((v (attribute-string (car names) nd)))
          (loop (cdr names) (if v (cons (list (car names) v) out) out))))))

(define (mml-element name)
  (let* ((nd (current-node))
         (block (and (equal? name "math")
                     (member (gi (parent nd)) '("equation" "informalequation"))))
         (attributes (mml-attributes nd)))
    (make element gi: name
          attributes: (if (and block (not (attribute-string "display" nd)))
                          (cons (list "display" "block") attributes)
                          attributes)
      (process-children))))

(default
  (let ((g (gi)))
    (if (and g (> (string-length g) 4) (equal? (substring g 0 4) "mml:"))
        (mml-element (substring g 4 (string-length g)))
        (process-children))))
(element subscript (make element gi: "sub" (process-children)))
(element superscript (make element gi: "sup" (process-children)))
(element info (empty-sosofo))
;; an index term is the printed book's: nothing of it on a page
(element indexterm (empty-sosofo))

(element example
  (make element gi: "figure" attributes: (if (id) (list (list "class" "example") (list "id" (id))) '(("class" "example")))
    (make element gi: "figcaption" (process-node-list (children (title-node (current-node)))))
    (process-children)))

(element productionset
  (make element gi: "div" attributes: '(("class" "grammar")) (process-children)))
(element production
  (make element gi: "div" attributes: (list (list "class" "production") (list "id" (id)))
    (process-children)))
(element lhs
  (sosofo-append
    (make element gi: "a" attributes: (list (list "class" "lhs") (list "href" (string-append "#" (id (parent (current-node))))))
      (process-children))
    (make element gi: "span" attributes: '(("class" "defines")) (literal "::="))))
(element rhs (make element gi: "span" attributes: '(("class" "rhs")) (process-children)))
(element nonterminal
  (let ((target (element-with-id (attribute-string "def"))))
    (if (node-list-empty? target)
        (make element gi: "span" attributes: '(("class" "nonterminal")) (process-children))
        (make element gi: "a" attributes: (list (list "class" "nonterminal") (list "href" (href-to target (current-node))))
          (process-children)))))

;; an address, linked where it says where to (xlink:href)
(element uri
  (let ((href (attribute-string "xlink:href")))
    (if href
        (make element gi: "a" attributes: (list (list "href" href)) (process-children))
        (make element gi: "code" (process-children)))))

;; a link out of the book (xlink:href), or into it (linkend)
(element link
  (let ((href (attribute-string "xlink:href"))
        (end (attribute-string "linkend")))
    (cond (href (make element gi: "a" attributes: (list (list "href" href)) (process-children)))
          (end (make element gi: "a" attributes: (list (list "href" (href-to (element-with-id end) (current-node))))
                 (process-children)))
          (else (process-children)))))

(element xref
  (let ((target (element-with-id (attribute-string "linkend"))))
    (make element gi: "a" attributes: (list (list "href" (href-to target (current-node))))
      (literal (title-text target)))))

</style-specification-body>
</style-specification>
</style-sheet>

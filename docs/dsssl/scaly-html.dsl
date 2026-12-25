<!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN" [
<!ENTITY html.dsl SYSTEM "../docbook/dsssl/html.dsl" CDATA DSSSL>
]>
<!--
    scaly-html.dsl: the books of Scaly as pages of the site, The Scaly
    Programming Language (scaly-spec.xml, website/lang) and Machine
    Learning with Scaly in English and in German (scaly-ml.xml,
    scaly-ml.de.xml, both in website/ml), set by the Scaly DSSSL engine
    with the dazy stylesheets for DocBook, of which docbook/ is a copy
    (docbook/dazy.outfit says its version):

      dazzle -t sgml-html -d dsssl/scaly-html.dsl docbook/xml.dcl book.xml

    started in the directory the pages are to lie in (docs/books.sh runs
    it). A stylesheet over html.dsl: a page for each part, chapter and
    appendix, the contents on the first one, the index of the book as a
    page, a box on every page that searches it. Here is only what these
    books want otherwise: the names of their files, which are the
    addresses the site has had for them; the portal's look and the
    script of the listings beside the stylesheets' own; the way to the
    PDF, the other language and the rest of the site; a drawing as an
    object; a nonterminal of the grammar as a link to its production.
-->
<style-sheet>
<style-specification use="html">
<style-specification-body>

;; ------------------------------------------------------------- parameters

;; What the names of a book's files carry for its language: nothing in
;; English. The German book is set with ".de" (docs/books.sh says so on
;; the command line), and so both languages of a book stand in one
;; directory: field.htm and field.de.htm, index.html and index.de.html.
(define %book-suffix% "")

;; The file the box of the search reads, one for each language.
(define %html-search-data% (string-append "dazy-index" %book-suffix% ".js"))

;; Behind dazy.css, which the stylesheets write: the two faces of the
;; site, which the site serves itself (website/fonts), and the books'
;; own look (book/book.css, laid beside the pages).
(define %html-css-more% '("../fonts/fonts.css" "book.css"))

;; Behind the script of the search: the words of the language
;; (book/words.js), the listings that run (runnable.js, which
;; docs/runnable.py writes) and what the pages do with both
;; (book/book.js): a listing coloured, copied, run in the page.
(define %html-script-more% '("words.js" "runnable.js" "book.js"))

;; ------------------------------------------------------------- the files

;; The addresses the site has had for these books stay: a chapter is
;; its xml:id and .htm, the first page index.html.
(define (page-file nd)
  (if (top-element? nd)
      (string-append %html-root-name% %book-suffix% ".html")
      (string-append (page-name nd) %book-suffix% ".htm")))

;; A book is known by the xml:id of its element, and its PDF is named
;; by it: scaly-spec.pdf, scaly-ml.pdf, scaly-ml.de.pdf.
(define (book-id nd)
  (let ((id (attr-text "xml:id" (document-element nd))))
    (if id id "book")))

(define (book-pdf nd)
  (string-append (book-id nd) %book-suffix% ".pdf"))

;; Has the book another language beside it? Machine Learning with Scaly
;; has, English and German.
(define (two-languages? nd)
  (equal? (book-id nd) "scaly-ml"))

;; The same page in the other language.
(define (other-language-file nd)
  (if (top-element? nd)
      (string-append %html-root-name% (other-suffix) ".html")
      (string-append (page-name nd) (other-suffix) ".htm")))

(define (other-suffix)
  (if (equal? %book-suffix% "") ".de" ""))

;; --------------------------------------------- the words of these pages

(define %scaly-words-de%
  '(("Start reading" "Lesen") ("The PDF" "Das PDF")
    ("The playground" "Der Playground") ("The language" "Die Sprache")
    ("Elsewhere" "Anderswo") ("other-language" "English")))

(define (scaly-word en nd)
  (if (equal? (language-of nd) "de")
      (let ((own (assoc en %scaly-words-de%)))
        (if own (cadr own) en))
      (if (equal? en "other-language") "Deutsch" en)))

;; ------------------------------------------------- around the text

;; Where a book leads to beside its own pages: its other language, its
;; PDF, the pages to try things on, the source, the site. A list of
;; (text address).
(define (elsewhere nd)
  (append
    (if (two-languages? nd)
        (list (list (scaly-word "other-language" nd) (other-language-file nd) "language"))
        '())
    (list (list "PDF" (book-pdf nd) #f))
    (if (two-languages? nd)
        (list (list (scaly-word "The playground" nd) "../play/" #f)
              (list (scaly-word "The language" nd) "../lang/" #f))
        (list (list "Tour" "../play/tour.html" #f)))
    (list (list "GitHub" "https://github.com/rschleitzer/Scaly" #f))))

(define (elsewhere-links nd)
  (hb "nav" (list (list "class" "elsewhere") (list "aria-label" (scaly-word "Elsewhere" nd)))
    (let loop ((rest (elsewhere nd)) (out (empty-sosofo)))
      (if (null? rest)
          out
          (loop (cdr rest)
                (sosofo-append out
                  (h "a" (list (list "href" (cadr (car rest)))
                               (list "class" (car (cdr (cdr (car rest))))))
                    (literal (car (car rest))))))))))

;; Over the text of a page, as html-pages.dsl has it, and two things
;; more: before the line of the pages the way back to the site, behind
;; the steps the links that lead out of the book.
(define (page-top nd)
  (let ((top (document-element nd)))
    (hb "header" '(("class" "page-top"))
      (line-end)
      (hb "a" (list (list "class" "skip") (list "href" (string-append "#" (main-id nd))))
        (literal (gentext "html-skip" nd)))
      (hb "a" '(("class" "portal") ("href" "../")) (literal "scaly.io"))
      (if %html-trail% (trail nd) (empty-sosofo))
      (if (search? top) (search-box nd top) (empty-sosofo))
      (steps nd #f)
      (elsewhere-links nd))))

;; ------------------------------------------------------- the first page

;; Where reading begins: the first page that is no part (a part's page
;; is its title and its contents).
(define (first-reading nd)
  (let loop ((page (next-page nd)))
    (if (and (not (node-list-empty? page)) (equal? (gi page) "part"))
        (loop (next-page page))
        page)))

;; A book, as html-book.dsl has it, and under its title matter the
;; ways into it: the first chapter, the PDF, and for the language the
;; tour in the browser.
(define (division)
  (let* ((nd (current-node))
         (body (children-except nd %division-front%)))
    (in-page nd
      (elb "section"
        (line-end)
        (if (titlepage-wanted? nd)
            (titlepage nd)
            (process-node-list (chosen (titlepage-candidates nd) '("title" "subtitle"))))
        (if (top-element? nd) (book-actions nd) (empty-sosofo))
        (if (contents-wanted? nd)
            (contents nd)
            (page-contents nd))
        (lists-of-titles nd)
        (process-node-list body)))))

(define (action class address text)
  (h "a" (list (list "class" class) (list "href" address)) (literal text)))

(define (book-actions nd)
  (let ((first (first-reading nd)))
    (hb "p" '(("class" "actions"))
      (if (node-list-empty? first)
          (empty-sosofo)
          (action "button primary" (address-of first) (scaly-word "Start reading" nd)))
      (if (two-languages? nd)
          (empty-sosofo)
          (action "button" "../play/tour.html" "Take the tour in the browser"))
      (action "button" (book-pdf nd) (scaly-word "The PDF" nd))
      (if (two-languages? nd)
          (action "button" (other-language-file nd) (scaly-word "other-language" nd))
          (empty-sosofo)))))

;; ----------------------------------------------------------------- rules

;; A picture, as html-media.dsl has it, but a drawing (SVG) is an object
;; and no img: only an object may load the formula font its letters ask
;; for (fonts/ beside the pages). Its alt is its label and its content.
(element imagedata
  (let* ((nd (current-node))
         (file (picture-file nd))
         (width (let ((w (css-length (attr "width" nd))))
                  (if w w (css-length (attr "contentwidth" nd)))))
         (depth (let ((d (css-length (attr "depth" nd))))
                  (if d d (css-length (attr "contentdepth" nd)))))
         (sized (styles (if width (string-append "width: " width) #f)
                        (if depth (string-append "height: " depth) #f))))
    (cond ((not file) (empty-sosofo))
          ((member (extension-of file) '("svg" "SVG"))
           (h "object" (list (list "id" (attr-text "xml:id" nd))
                             (list "type" "image/svg+xml")
                             (list "data" (media-address file))
                             (list "role" "img")
                             (list "aria-label" (alt-of (media-of nd)))
                             (list "style" sized))
             (literal (alt-of (media-of nd)))))
          (else
           (void "img" (list (list "id" (attr-text "xml:id" nd))
                             (list "src" (media-address file))
                             (list "alt" (alt-of (media-of nd)))
                             (list "style" sized)))))))

;; A nonterminal of the grammar leads to the production that defines it
;; (def: the xml:id of the production).
(element nonterminal
  (let ((to (target-of (attr "def"))))
    (if (node-list-empty? to)
        (in-line (process-children))
        (link-to-node to (el (line-name-of (current-node)) (process-children))))))

</style-specification-body>
</style-specification>
<external-specification id="html" document="html.dsl">
</style-sheet>

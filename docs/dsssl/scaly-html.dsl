<!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN" [
<!ENTITY html.dsl SYSTEM "../docbook/dsssl/html.dsl" CDATA DSSSL>
]>
<!--
    scaly-html.dsl: the books of Scaly as pages of the site, The Scaly
    Book, a set of three: Installation, the User's Guide and the
    Developer's Guide (scaly-book.xml, website/lang; in German
    scaly-book.de.xml, website/lang/de), and Machine
    Learning with Scaly in English and in German (scaly-ml.xml,
    scaly-ml.de.xml, both in website/ml), set by the Scaly DSSSL engine
    with the dazy stylesheets for DocBook, of which docbook/ is a copy
    (docbook/dazy.outfit says its version):

      dazzle -t sgml-html -d dsssl/scaly-html.dsl docbook/xml.dcl book.xml

    started in the directory the pages are to lie in, or told it with
    %html-dir% (tools/set.sh runs it for the set, docs/books.sh for the
    other book). A stylesheet over html.dsl: a page for each book, part,
    chapter and appendix, the contents on the first one, the index of
    each book as a page, a box on every page that searches all of them. Here is only what these
    books want otherwise, each said where the outfit has a parameter or
    a place for it and no rule of the outfit written again: the names of
    their files, which are the addresses the site has had for them; the
    portal's look and the script of the listings beside the stylesheets'
    own; the way to the PDF, the other language and the rest of the
    site; a drawing as an object.
-->
<style-sheet>
<style-specification use="html">
<style-specification-body>

;; ------------------------------------------------------------- the files

;; The addresses the site has had for these books stay: a chapter is
;; its xml:id and .htm, the first page index.html.
(define %html-ext% ".htm")
(define %html-root-ext% ".html")

;; The German book on machine learning is set with ".de" here (docs/books.sh says so on the
;; command line), and so both languages of a book stand in one
;; directory: field.htm and field.de.htm, index.html and index.de.html,
;; dazy-index.js and dazy-index.de.js.
(define %html-name-suffix% "")

;; The pages of the three books of the set lie in one directory, as the
;; pages of the one book did that the site has had there: a chapter of
;; the User's Guide keeps its address.
(define %html-book-dirs% #f)

;; The way from a page to the top of the site: the pages lie in a
;; directory of it (lang/, ml/), and those of a set in another language
;; one further down (lang/de/), where tools/set.sh says "../../" for the
;; run. Everything a page leads to outside its book is said from there;
;; book/book.js reads the way off the link to scaly.io at the head of a
;; page.
(define %site% "../")

;; Where the PDFs of the set's books lie, as a page says it: "" beside
;; the pages, "../", an address with a slash at its end -- or #f, and no
;; page of the set names a PDF (tools/set.sh defines it where it is told
;; SET_PDFS). And what the name of each begins with, before the name of
;; its book: scaly-user.pdf is the book with the xml:id book-user.
(define %book-pdfs% #f)
(define %book-pdf-prefix% "scaly-")

;; What stands between the name of the book and ".pdf": nothing, or ".de"
;; where the books of two languages hang side by side (SET_PDF_SUFFIX of
;; tools/set.sh).
(define %book-pdf-suffix% "")

;; The pictures of a book are laid beside its pages by docs/books.sh,
;; which has them drawn by their programs (docs/figures.py) into the
;; directory of the pages: there is none beside the document for the
;; engine to copy, and a page names a picture as the document does
;; (fig/tanh.png).
(define %html-copy-media% #f)

;; ------------------------------------------------- the look, the scripts

;; Behind dazy.css, which the stylesheets write: the two faces of the
;; site, which the site serves itself (website/fonts), and the books'
;; own look (book/book.css, laid beside the pages).
(define %html-css-more% (list (string-append %site% "fonts/fonts.css") "book.css"))

;; Behind the script of the search: the words of the language
;; (book/words.js), the listings that run (runnable.js, which
;; docs/runnable.py writes) and what the pages do with both
;; (book/book.js): a listing coloured, copied, run in the page. The
;; colours of Scaly are that script's: the listings of these books say
;; no language, so the stylesheets colour none of them, and the script
;; has the words of the language as ./mkp generates them from its
;; grammar. (A listing that does say a language is coloured by the
;; stylesheets, and the script leaves it as they made it.)
(define %html-script-more% '("words.js" "runnable.js" "book.js"))

;; ---------------------------------------------------- what a book is

;; A book that is a document of its own is known by the xml:id of its
;; element, and its PDF is named by it: scaly-ml.pdf, scaly-ml.de.pdf.
(define (book-id nd)
  (let ((id (attr-text "xml:id" (document-element nd))))
    (if id id "book")))

;; Is the document a set of books?
(define (in-set? nd)
  (equal? (gi (document-element nd)) "set"))

;; The PDF of a book of the set, by the xml:id of the book: book-user is
;; scaly-user.pdf, where the PDFs lie.
(define (set-book-pdf book)
  (let ((id (attr-text "xml:id" book)))
    (string-append %book-pdfs% %book-pdf-prefix%
                   (substring id 5 (string-length id)) %book-pdf-suffix% ".pdf")))

;; The PDF a page leads to: that of its book -- #f on a page of the set
;; that is in no book (the first one), and on every page of the set
;; where no PDFs are said to lie.
(define (book-pdf nd)
  (if (in-set? nd)
      (let ((book (book-of nd)))
        (if (and %book-pdfs% book) (set-book-pdf book) #f))
      (string-append (book-id nd) %html-name-suffix% ".pdf")))

;; Has the book another language beside it, in the same directory? Machine
;; Learning with Scaly has, English and German. (The set of the three
;; books has its languages in directories, and the switch between them on
;; every page is the outfit's: %html-alternates%, which tools/set.sh
;; defines for a run.)
(define (two-languages? nd)
  (equal? (book-id nd) "scaly-ml"))

;; The same page in the other language: its name with the other suffix.
(define (other-language-file nd)
  (string-append (page-name nd)
                 (if (equal? %html-name-suffix% "") ".de" "")
                 (if (top-element? nd) %html-root-ext% %html-ext%)))

;; --------------------------------------------- the words of these pages

(define %scaly-words-de%
  '(("Start reading" "Lesen") ("The PDF" "Das PDF")
    ("The playground" "Der Playground") ("The language" "Die Sprache")
    ("Elsewhere" "Anderswo") ("other-language" "English")
    ("Tour" "Rundreise")
    ("Take the tour in the browser" "Die Rundreise im Browser machen")))

(define (scaly-word en nd)
  (if (equal? (language-of nd) "de")
      (let ((own (assoc en %scaly-words-de%)))
        (if own (cadr own) en))
      (if (equal? en "other-language") "Deutsch" en)))

;; ------------------------------------------------- around the text

;; The tour in the browser, for a German page in German: the first chapter
;; of the playground, which takes the language from its address.
(define (tour-address nd)
  (string-append %site% (if (equal? (language-of nd) "de")
                            "play/playground.html?lang=de"
                            "play/tour.html")))

;; Where a book leads to beside its own pages: its other language, its
;; PDF, the pages to try things on, the source. A list of (text address
;; class).
(define (elsewhere nd)
  (append
    (if (two-languages? nd)
        (list (list (scaly-word "other-language" nd) (other-language-file nd) "language"))
        '())
    (if (book-pdf nd)
        (list (list "PDF" (book-pdf nd) #f))
        '())
    (if (two-languages? nd)
        (list (list (scaly-word "The playground" nd) (string-append %site% "play/") #f)
              (list (scaly-word "The language" nd) (string-append %site% "lang/") #f))
        (list (list (scaly-word "Tour" nd) (tour-address nd) #f)))
    (list (list "GitHub" "https://github.com/rschleitzer/Scaly" #f))))

;; At the head of every page, behind the way to the pages around it (the
;; outfit's place for it): the links that lead out of the book, and the
;; way back to the site, which the style sheet puts first in the row,
;; before the line that says where the page is.
(define ($html-page-top$ nd)
  (sosofo-append
    (hb "nav" (list (list "class" "elsewhere") (list "aria-label" (scaly-word "Elsewhere" nd)))
      (let loop ((rest (elsewhere nd)) (out (empty-sosofo)))
        (if (null? rest)
            out
            (loop (cdr rest)
                  (sosofo-append out
                    (h "a" (list (list "href" (cadr (car rest)))
                                 (list "class" (car (cdr (cdr (car rest))))))
                      (literal (car (car rest)))))))))
    (hb "a" (list '("class" "portal") (list "href" %site%)) (literal "scaly.io"))))

;; ------------------------------------------------------- the first page

;; Where reading begins: the first page that is no part (a part's page
;; is its title and its contents).
(define (first-reading nd)
  (let loop ((page (next-page nd)))
    (if (and (not (node-list-empty? page)) (equal? (gi page) "part"))
        (loop (next-page page))
        page)))

(define (action class address text)
  (h "a" (list (list "class" class) (list "href" address)) (literal text)))

;; The PDFs of the books of a set, a button each that says the book.
(define (set-pdfs nd)
  (let loop ((books (select-elements (children nd) "book")) (out (empty-sosofo)))
    (if (node-list-empty? books)
        out
        (loop (node-list-rest books)
              (sosofo-append out
                (h "a" (list (list "class" "button")
                             (list "href" (set-book-pdf (node-list-first books))))
                  (title-again (node-list-first books))
                  (literal " (PDF)")))))))

;; Under the title matter of a book, above its contents (the outfit's
;; place for it): the ways into it -- the first chapter, the PDF, for
;; the language the tour in the browser, for a book in two languages the
;; other one. The first page of the set leads to the tour and to the PDF
;; of each of its books, the first page of a book of the set to its
;; first chapter and to its PDF.
(define ($html-under-title$ nd)
  (let ((first (first-reading nd)))
    (cond ((and (in-set? nd) (top-element? nd))
           (hb "p" '(("class" "actions"))
             (action "button primary" (tour-address nd) (scaly-word "Take the tour in the browser" nd))
             (if %book-pdfs% (set-pdfs nd) (empty-sosofo))))
          ((and (in-set? nd) (equal? (gi nd) "book"))
           (hb "p" '(("class" "actions"))
             (if (node-list-empty? first)
                 (empty-sosofo)
                 (action "button primary" (address-of first) (scaly-word "Start reading" nd)))
             (if (book-pdf nd)
                 (action "button" (book-pdf nd) (scaly-word "The PDF" nd))
                 (empty-sosofo))))
          ((top-element? nd)
           (hb "p" '(("class" "actions"))
             (if (node-list-empty? first)
                 (empty-sosofo)
                 (action "button primary" (address-of first) (scaly-word "Start reading" nd)))
             (if (two-languages? nd)
                 (empty-sosofo)
                 (action "button" (tour-address nd) (scaly-word "Take the tour in the browser" nd)))
             (action "button" (book-pdf nd) (scaly-word "The PDF" nd))
             (if (two-languages? nd)
                 (action "button" (other-language-file nd) (scaly-word "other-language" nd))
                 (empty-sosofo))))
          (else (empty-sosofo)))))

;; -------------------------------------------------------------- pictures

;; A picture in the page (the outfit's place for it): a drawing (SVG) is
;; an object and no img -- only an object may load the formula font its
;; letters ask for (fonts/ beside the pages) --, with what stands for it
;; as its label and its content; any other picture the img the outfit
;; makes of it.
(define ($html-picture$ nd address alt sizes)
  (if (member (extension-of address) '("svg" "SVG"))
      (h "object" (list (list "id" (attr-text "xml:id" nd))
                        (list "type" "image/svg+xml")
                        (list "data" address)
                        (list "role" "img")
                        (list "aria-label" alt)
                        (list "style" sizes))
        (literal alt))
      (void "img" (list (list "id" (attr-text "xml:id" nd))
                        (list "src" address)
                        (list "alt" alt)
                        (list "style" sizes)))))

</style-specification-body>
</style-specification>
<external-specification id="html" document="html.dsl">
</style-sheet>

;; html-param.dsl -- the parameters of the HTML stylesheets alone.
;;
;; What the pages and the HTML pages both read is in param.dsl -- the
;; numbering, the title pages, the contents, the switches for what is in
;; a document for whoever writes it; a parameter there that means
;; nothing in HTML (a margin, a font, what stays on one page) is not
;; read. Here is what only HTML has.
;;
;; Every definition has its comment over it, and the groups are divided
;; by a line of equal signs, as in param.dsl.

;; ==== HTML: pages

;; Is the whole document ONE page? #f: a set or a book is divided into
;; pages by its parts (%html-page-elements%, %html-section-page-depth%).
(define %html-one-page% #f)

;; The elements that have a page of their own where they stand in a set,
;; a book, a part or a reference that has one. (An article that is the
;; document is one page with all that is in it.)
(define %html-page-elements%
  '("book" "part" "reference" "preface" "chapter" "appendix" "article"
    "topic" "glossary" "bibliography" "index" "setindex" "colophon"
    "dedication" "acknowledgements" "refentry"))

;; How deep the sections go that have a page of their own, in what has
;; one: 0 for none, 1 for the sections of a chapter or an article, 2 for
;; theirs too.
(define %html-section-page-depth% 0)

;; Has each book of a set a directory of its own, named after the book
;; (its xml:id, else its place: "book-2"), with the book's first page as
;; the first page there? The pages of the set itself, the style sheet,
;; the scripts and the pictures lie above them, and every address goes
;; the way between. #f: all pages of a set in one directory.
(define %html-book-dirs% #t)

;; Where sections have pages of their own: does the FIRST section of a
;; chapter stay on the chapter's page -- so that the page of a chapter
;; is not its heading and a list of its sections alone, and a reader
;; begins to read where the chapter begins? #f: every section down to
;; the depth has its page.
(define %html-first-section-stays% #f)

;; Are the names of the files, and of the directories of the books of a
;; set, in small letters, whatever the IDs they are made of are written
;; in ("Tides" -> tides.html)? Some servers tell capitals apart and some
;; file systems do not; small letters are the same everywhere. The names
;; of the places IN a page stay the IDs they are. #f: as the IDs are
;; written.
(define %html-small-names% #f)

;; The name of the first page, without what its file's name ends in.
;; (Every other page is named after the xml:id of its element, or after
;; its place under the nearest element that has one.)
(define %html-root-name% "index")

;; What the name of a page's file ends in.
(define %html-ext% ".html")

;; What the name of the FIRST page's file ends in, where that is another
;; (".html" for index.html beside pages that end in ".htm"). #f: as
;; %html-ext%.
(define %html-root-ext% #f)

;; What stands before the ending in the name of every page, of the index
;; page that is made and of the file of the search (".de": why.de.html,
;; index.de.html, dazy-index.de.js) -- so that two books, the same book
;; in two languages, lie in ONE directory, each with its pages, its
;; index and its search, and share the style sheet and the script. "":
;; nothing.
(define %html-name-suffix% "")

;; The directory the pages are written into, made where the engine is
;; started: "site", "out/html". With the engine started beside the
;; document, the pictures the document names from where it lies are
;; found from the pages. A path that begins with a slash is one from the
;; top of the file system and is taken as it is ("/srv/www/book"): the
;; pages then say %html-media-base%. #f: where the engine is started.
(define %html-dir% #f)

;; Are the pictures, films and sounds the document names from where it
;; lies copied beside the pages, each under the path the document says
;; ("fig/plan.svg" in the directory of the pages), so that the directory
;; can be moved or sent as it is? The engine reads them from where it is
;; started -- beside the document -- and says one that is not there. It
;; needs an engine that can lay a file beside what it writes (a dazzle of
;; 2026-12-25 or newer; the stylesheets ask): with another, and with #f,
;; nothing is copied and a picture is addressed where it lies
;; (%html-media-base%).
(define %html-copy-media% #t)

;; A directory under that of the pages for everything that is copied
;; ("media": "media/fig/plan.svg"). #f: none -- a picture lies under the
;; pages as it lies under the document. A picture the document names
;; from outside its directory ("../shared/logo.png") is copied by its
;; path without the steps up ("shared/logo.png").
(define %html-media-dir% #f)

;; For pictures that are NOT copied: what is put before the address of
;; one that is said from where the document lies ("fig/plan.svg"), the
;; way from the pages to the document's directory, ending in a slash
;; ("../", "https://a.example/b/"). Said, nothing is copied. #f: where
;; pictures are copied, nothing; else the way back up from %html-dir%
;; -- right where the engine is started beside the document. Started
;; elsewhere (in the directory of the pages, with the document one
;; above) the stylesheets cannot know the way, and nothing can be
;; copied: say it.
(define %html-media-base% #f)

;; ==== HTML: what a page has around its text

;; How deep the sections go that the contents of a page name: those of
;; the page's own element, counted from it.
(define %html-page-toc-depth% 2)

;; Has a page the line of the pages it stands in at its head, from the
;; first page down to itself?
(define %html-trail% #t)

;; Has a page the links to the page before it and behind it at its foot,
;; with their titles? (Those at its head it has always.)
(define %html-foot-steps% #t)

;; A line at the foot of every page, as text; #f for none.
(define %html-foot-text% #f)

;; ==== HTML: the same pages in other languages

;; The same document in other languages, for the switch from every page
;; to the same page in each of them: a list with an entry for each such
;; language, which says three things --
;;
;;   (define %html-alternates%
;;     (list (list "de" "de/" #t)))
;;
;; -- the language, as a page says one ("de", "pt-BR"); what stands
;; before the file of a page there, said from the directory of THESE
;; pages and ending in a slash ("de/", "../", an address on a server);
;; and the pages that are there: #t where every page of this document is
;; there too, else a list of the files of those that are, each as it is
;; named from the directory of the pages ("index.html", "moon.html",
;; "tides/moon.html" for a page in the directory of a book). The two
;; documents have the same IDs, so a page has the same name in both; a
;; page the other language has not has no switch to it, and a document
;; says which pages it has with %html-pages-list%. A fourth thing where
;; the pages there have another %html-name-suffix% than these -- the
;; same book in two languages in ONE directory: (list "de" "" #t ".de").
;; The switch stands at the head of the page, behind the way to the
;; pages around it, and says the name the language has in itself
;; ("Deutsch": the word "language-name" of its words, the language as it
;; is written here where the stylesheets have none); the head of the
;; page names the same address as a link of the kind alternate. '(): no
;; page has a switch, and no page says anything of another language.
(define %html-alternates% '())

;; Is nothing written but the list of the pages the document has -- the
;; name of the file it is written into, in %html-dir%: the file of every
;; page as it is named from the directory of the pages, a line each, in
;; the order a reader goes through them? It is what %html-alternates% of
;; the same document in another language names, made by a run before
;; that of the pages. #f: the pages are written.
(define %html-pages-list% #f)

;; ==== HTML: places for what is one's own

;; What stands under the title matter of a set, a book or an article on
;; its first page, above its contents: a procedure of the element that
;; gives what is written there -- a line that leads to the PDF of the
;; book, say:
;;
;;   (define ($html-under-title$ nd)
;;     (h "p" '(("class" "also"))
;;       (h "a" (list (list "href" (shared-address "tides.pdf" nd)))
;;         (literal "This book as a PDF"))))
;;
;; (h writes an element of HTML, shared-address the address of a file in
;; the directory of the pages from the page of an element: html-lib.dsl.)
;; As it comes: nothing.
(define ($html-under-title$ nd) (empty-sosofo))

;; What stands at the head of EVERY page, behind the way to the pages
;; around it: a procedure of the page's element -- a link, a button, a
;; switch of one's own script. The style sheet lays the head out as a
;; row. As it comes: nothing.
(define ($html-page-top$ nd) (empty-sosofo))

;; A picture as a page has it: a procedure of the imagedata, the address
;; of its file from the page, the text that stands for it, and the
;; width and height the document says, as the value of a style
;; attribute (#f for none). As it
;; comes: an img. Defined again it writes another element -- an object
;; for a drawing that loads a font of its own:
;;
;;   (define ($html-picture$ nd address alt sizes)
;;     (h "object" (list (list "data" address) (list "type" "image/svg+xml")
;;                       (list "style" sizes))
;;       (literal alt)))
(define ($html-picture$ nd address alt sizes)
  (void "img" (list (list "id" (attr-text "xml:id" nd))
                    (list "src" address)
                    (list "alt" alt)
                    (list "style" sizes))))

;; ==== HTML: the look

;; The name of the style sheet the stylesheets write beside the pages
;; and every page names. #f: none is written and none is named.
(define %html-css-file% "dazy.css")

;; Style sheets of one's own, by their addresses, a list of strings: an
;; address with a scheme or from the top of a host as it is, any other
;; from the directory of the pages (a page in the directory of a book
;; says the way up before it). Each is named by every page behind the
;; one above, so what it says counts; with %html-css-file% #f they are
;; the only ones.
(define %html-css-more% '())

;; Scripts of one's own, by their addresses as those of the style
;; sheets, a list of strings: named by every page, run when it has been
;; read.
(define %html-script-more% '())

;; Are the words of a listing in colours -- comments, strings, keywords,
;; numbers, the tags and attributes of markup --, where the listing says
;; its language (language="dsssl") and the stylesheets know how that is
;; read (%html-code-languages%, html-code.dsl)? Each is a span with a
;; class, and the style sheet says the colours, light and dark. #f: a
;; listing is its text, with the class language-... on its code for a
;; script of one's own.
(define %html-code-colors% #t)

;; ==== HTML: the index and the search

;; Has every page a box to search the index with -- what is typed is
;; looked for among the index terms, and the entries are shown at once?
;; #f: no box, no script, no data. (Without scripts in the browser the
;; box is a link to the index.)
(define %html-search% #t)

;; Are the titles of chapters and sections searched too, and shown under
;; the entries of the index? In a document without index terms they are
;; all the box finds.
(define %html-search-titles% #t)

;; The name of the script the stylesheets write beside the pages for the
;; box.
(define %html-search-script% "dazy-search.js")

;; The name of the file the stylesheets write the entries of the index
;; and the titles into, for that script: a script itself, read when the
;; box is first used.
(define %html-search-data% "dazy-index.js")

;; The name of an index page that is MADE for a document that has index
;; terms and no index (or setindex) of its own -- without what a file's
;; name ends in: "genindex". Every term of the document is filed on it,
;; as on the page of an index element; it is the last page, and in a
;; document of one page its last section. #f: no such page -- as the
;; printed pages have no index where the document has none; the box
;; searches the terms all the same.
(define %html-generated-index% #f)

;; How many entries of the index the box shows at most.
(define %html-search-entries% 12)

;; How many titles the box shows at most.
(define %html-search-titles-shown% 8)

;; In a set of books the box shows what it found in the book that is
;; read first, and what it found in each other book under that book's
;; title: so many entries and so many titles of each at most.
(define %html-search-other-books% 3)

;; The elements whose titles a place in the index is named by: the
;; nearest of them an index term stands in.
(define %html-index-places%
  '("section" "sect1" "sect2" "sect3" "sect4" "sect5" "simplesect"
    "refsection" "refsect1" "refsect2" "refsect3" "refentry" "preface"
    "chapter" "appendix" "article" "topic" "glossary" "bibliography"
    "colophon" "dedication" "acknowledgements" "part" "reference" "book"))

;; ==== HTML: mathematics

;; Is MathML written into the page as MathML, for the browser to set?
;; #f: only the text of a formula is.
(define %html-mathml% #t)

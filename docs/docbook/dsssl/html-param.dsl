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

;; The name of the first page, without what its file's name ends in.
;; (Every other page is named after the xml:id of its element, or after
;; its place under the nearest element that has one.)
(define %html-root-name% "index")

;; What the name of a page's file ends in.
(define %html-ext% ".html")

;; The directory the pages are written into, made where the engine is
;; started: "site", "out/html". With the engine started beside the
;; document, the pictures the document names from where it lies are
;; found from the pages. A path that begins with a slash is one from the
;; top of the file system and is taken as it is ("/srv/www/book"): the
;; pages then say %html-media-base%. #f: where the engine is started.
(define %html-dir% #f)

;; What is put before the address of a picture that is said from where
;; the document lies ("fig/plan.svg"): the way from the pages to the
;; document's directory, ending in a slash ("../", "https://a.example/b/").
;; #f: nothing where the pages are written beside the document, and the
;; way back up from %html-dir% -- right where the engine is started
;; beside the document. Started elsewhere (in the directory of the
;; pages, with the document one above), or with a %html-dir% from the
;; top of the file system, the stylesheets cannot know the way: say it.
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

;; ==== HTML: the look

;; The name of the style sheet the stylesheets write beside the pages
;; and every page names. #f: none is written and none is named.
(define %html-css-file% "dazy.css")

;; Style sheets of one's own, by their addresses as a page says them: a
;; list of strings. Each is named by every page behind the one above, so
;; what it says counts; with %html-css-file% #f they are the only ones.
(define %html-css-more% '())

;; Scripts of one's own, by their addresses, a list of strings: named by
;; every page, run when it has been read.
(define %html-script-more% '())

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

;; How many entries of the index the box shows at most.
(define %html-search-entries% 12)

;; How many titles the box shows at most.
(define %html-search-titles-shown% 8)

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

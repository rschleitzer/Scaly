;; html-pages.dsl -- a page of HTML: its file, its head, what stands
;; around its text -- the pages it stands in, the search, the way to the
;; page before it and behind it --, the footnotes at its end; and the
;; files the stylesheets write beside the pages; and the way from a page
;; to the same page in another language.
;;
;; The element of the document is the first page, whatever it is. In a
;; set or a book the parts, the chapters and what stands beside them are
;; pages of their own (html-lib.dsl, page?): the rule of such an element
;; writes its file where it is met, and is nothing in the page around it
;; but a line of that page's contents.

;; ------------------------------------------------------------- the file

;; The page of an element: a file of its own, with what is given as its
;; text.
(define (html-page nd content)
  (let ((file (make entity
                system-id: (page-file nd)
                (make document-type name: "html")
                (hb "html" (list (list "lang" (page-language nd)))
                  (line-end)
                  (page-head nd)
                  (hb "body" (list (list "class" (string-append "page " (gi nd))))
                    (line-end)
                    (page-top nd)
                    (hb "main" (list (list "id" (main-id nd)))
                      (line-end)
                      content
                      (page-notes nd))
                    (page-foot nd))))))
    ;; (a book of a set in the directory of its own: its pages are
    ;; written inside this, and lie there with it)
    (if (book-dir? nd)
        (make directory path: (dir-of nd) file)
        file)))

;; What an element makes: a page of its own where it has one -- the
;; element of the document has its page from the root rule --, else what
;; is given, where it stands.
(define (in-page nd content)
  (if (and (page? nd) (not (top-element? nd)))
      (html-page nd content)
      content))

;; The name the text of a page has, for the link that skips what stands
;; before it. (Made so that it is no name of the document's.)
(define (main-id nd)
  (free-name "text"))

;; ------------------------------------------------------------- the head

(define (page-head nd)
  (let ((top (document-element nd)))
    (hb "head" '()
      (line-end)
      (void "meta" '(("charset" "utf-8")))
      (line-end)
      (void "meta" '(("name" "viewport") ("content" "width=device-width, initial-scale=1")))
      (line-end)
      (hb "title" '()
        (literal (title-text nd)
                 (if (top-element? nd)
                     ""
                     (string-append " \U-2013; " (bare-title-text top)))))
      (void "meta" '(("name" "generator") ("content" "dazy stylesheets for DocBook, dazzle")))
      (line-end)
      (page-styles nd)
      (related "home" top nd)
      (related "up" (if (top-element? nd) (empty-node-list) (parent nd)) nd)
      (related "prev" (previous-page nd) nd)
      (related "next" (next-page nd) nd)
      (if (and (node-list-empty? (next-page nd)) (index-generated? top) (not (one-page? top)))
          (sosofo-append
            (void "link" (list (list "rel" "next")
                               (list "href" (shared-address (generated-index-address top) nd))
                               (list "title" (gentext "index" nd))))
            (line-end))
          (empty-sosofo))
      ;; (the index the page leads to: its own book's in a set; and on
      ;; the first page of a set that has no index over all, the index
      ;; of each book, said with the book's title)
      (let ((index (index-address top nd)))
        (if (and index (not (node-list=? (index-for top nd) nd)))
            (sosofo-append
              (void "link" (list (list "rel" "index") (list "href" index)
                                 (list "title" (if (node-list-empty? (index-for top nd))
                                                   (gentext "index" nd)
                                                   (title-text (index-for top nd))))))
              (line-end))
            (empty-sosofo)))
      (let loop ((indexes (indexes-under top nd)) (out (empty-sosofo)))
        (if (node-list-empty? indexes)
            out
            (let ((index (node-list-first indexes)))
              (loop (node-list-rest indexes)
                    (sosofo-append
                      out
                      (void "link" (list (list "rel" "index") (list "href" (address-of index nd))
                                         (list "title" (string-append (bare-title-text (book-of index)) ": "
                                                                      (title-text index)))))
                      (line-end))))))
      (alternate-links (alternates-of nd))
      (page-scripts nd top))))

;; The style sheets a page names: the one the stylesheets write, in the
;; directory of the pages, and those of one's own behind it.
(define (page-styles nd)
  (sosofo-append
    (if %html-css-file%
        (style-link (shared-address %html-css-file% nd))
        (empty-sosofo))
    (let loop ((rest %html-css-more%) (out (empty-sosofo)))
      (if (null? rest)
          out
          (loop (cdr rest) (sosofo-append out (style-link (shared-address (car rest) nd))))))))

;; ... and the scripts: that of the search, and those of one's own.
(define (page-scripts nd top)
  (sosofo-append
    (if (search? top)
        (script-named (shared-address %html-search-script% nd))
        (empty-sosofo))
    (let loop ((rest %html-script-more%) (out (empty-sosofo)))
      (if (null? rest)
          out
          (loop (cdr rest) (sosofo-append out (script-named (shared-address (car rest) nd))))))))

(define (style-link address)
  (sosofo-append
    (void "link" (list (list "rel" "stylesheet") (list "href" address)))
    (line-end)))

(define (script-named address)
  (hb "script" (list (list "src" address) (list "defer" "defer"))))

;; A link of the head to another page: nothing where there is none, and
;; none to the page itself.
(define (related how to nd)
  (if (or (node-list-empty? to) (node-list=? to nd))
      (empty-sosofo)
      (sosofo-append
        (void "link" (list (list "rel" how)
                           (list "href" (address-of to nd))
                           (list "title" (title-text to))))
        (line-end))))

;; --------------------------------------------- what stands over the text

;; Over the text of a page: a link that skips to the text, the pages the
;; page stands in, the search, and the way to the pages around it.
(define (page-top nd)
  (let ((top (document-element nd)))
    (hb "header" '(("class" "page-top"))
      (line-end)
      (hb "a" (list (list "class" "skip") (list "href" (string-append "#" (main-id nd))))
        (literal (gentext "html-skip" nd)))
      (if %html-trail% (trail nd) (empty-sosofo))
      (if (search? top) (search-box nd top) (empty-sosofo))
      (steps nd #f)
      (language-switch (alternates-of nd) nd)
      ($html-page-top$ nd))))

;; ---------------------------------- the same page in another language

;; The file of a page as it is named from the directory of the pages:
;; with the directory of its book before it where the book has one. So
;; the pages are named in %html-alternates% and in the list of them
;; (%html-pages-list%).
(define (page-path nd)
  (string-append (way "" (dir-of nd)) (page-file nd)))

;; The same pages in other languages (%html-alternates%), for a page that
;; lies in a directory under that of the pages ("" for that itself) and
;; has a name: a list of (language address), one for each language that
;; HAS the page -- one that has it not is left out, so no page leads to a
;; page that is not there. The address is said from the page of `from`.
(define (alternates-there dir name first? from)
  (let loop ((rest %html-alternates%) (out '()))
    (if (null? rest)
        (reverse out)
        (let* ((entry (car rest))
               (pages (caddr entry))
               (suffix (if (> (length entry) 3) (list-ref entry 3) %html-name-suffix%))
               (path (string-append (way "" dir) (file-suffixed name first? suffix))))
          (loop (cdr rest)
                (if (or (equal? pages #t) (member path pages))
                    (cons (list (car entry) (shared-address (string-append (cadr entry) path) from)) out)
                    out))))))

(define (alternates-of nd)
  (if (null? %html-alternates%)
      '()
      (alternates-there (dir-of nd) (page-name nd) (or (top-element? nd) (book-dir? nd)) nd)))

;; In the head of a page: a link for each.
(define (alternate-links alternates)
  (let loop ((rest alternates) (out (empty-sosofo)))
    (if (null? rest)
        out
        (loop (cdr rest)
              (sosofo-append out
                (void "link" (list (list "rel" "alternate")
                                   (list "hreflang" (language-tag (car (car rest))))
                                   (list "href" (cadr (car rest)))
                                   (list "title" (language-own-name (car (car rest))))))
                (line-end))))))

;; Over its text: the switch, a link for each language by the name the
;; language has in itself. Nothing where no other language has the page.
(define (language-switch alternates nd)
  (if (null? alternates)
      (empty-sosofo)
      (hb "nav" (list (list "class" "languages") (list "aria-label" (gentext "html-languages" nd)))
        (let loop ((rest alternates) (out (empty-sosofo)))
          (if (null? rest)
              out
              (loop (cdr rest)
                    (sosofo-append out
                      (h "a" (list (list "rel" "alternate")
                                   (list "hreflang" (language-tag (car (car rest))))
                                   (list "lang" (language-tag (car (car rest))))
                                   (list "href" (cadr (car rest))))
                        (literal (language-own-name (car (car rest))))))))))))

;; The files of all pages of a document, as page-path names them, a line
;; each, in the order a reader goes through them: what %html-pages-list%
;; asks for.
(define (pages-listed top)
  (sosofo-append
    (let loop ((page top) (out (empty-sosofo)))
      (if (node-list-empty? page)
          out
          (loop (next-page page)
                (sosofo-append out (make formatting-instruction data: (page-path page)) (line-end)))))
    (if (and (index-generated? top) (not (one-page? top)))
        (sosofo-append (make formatting-instruction data: (file-of %html-generated-index% #f)) (line-end))
        (empty-sosofo))))

;; The pages a page stands in, from the first down to itself.
(define (trail nd)
  (hb "nav" (list (list "class" "trail") (list "aria-label" (gentext "html-trail" nd)))
    (h "ol" '()
      (let loop ((above (pages-above nd)) (out (empty-sosofo)))
        (if (node-list-empty? above)
            out
            (loop (node-list-rest above)
                  (sosofo-append out
                    (h "li" '()
                      (h "a" (list (list "href" (address-of (node-list-first above) nd)))
                        (short-line (node-list-first above))))))))
      (h "li" '()
        (h "span" '(("aria-current" "page")) (short-line nd))))))

(define (pages-above nd)
  (let loop ((n nd) (out (empty-node-list)))
    (if (top-element? n)
        out
        (loop (parent n) (node-list (parent n) out)))))

;; The label and the title of an element as one line, short where the
;; document has a short title.
(define (short-line nd)
  (sosofo-append
    (literal (heading-prefix nd))
    (short-title-again nd)))

(define (long-line nd)
  (sosofo-append
    (literal (heading-prefix nd))
    (title-again nd)))

;; The way to the pages around a page: the one before it, the one it is
;; in, the first, the one behind it. At the head they are words; at the
;; foot (foot?) the two beside it with their titles.
(define (steps nd foot?)
  (let ((before (previous-page nd))
        (behind (next-page nd))
        (top (document-element nd)))
    (if (and (node-list-empty? before) (node-list-empty? behind) (not (index-generated? top)))
        (empty-sosofo)
        (hb "nav" (list (list "class" (if foot? "page-steps foot" "page-steps"))
                        (list "aria-label" (gentext "html-pages" nd)))
          (step "prev" before nd foot? "\U-2190;" "html-previous")
          (if (or foot? (top-element? nd))
              (empty-sosofo)
              (sosofo-append
                (step "up" (parent nd) nd #f "\U-2191;" "html-up")
                (if (node-list=? (parent nd) top)
                    (empty-sosofo)
                    (step "home" top nd #f #f "html-home"))))
          (if (and (node-list-empty? behind) (index-generated? top) (not (one-page? top)))
              (h "a" (list (list "rel" "next")
                           (list "class" "next")
                           (list "href" (shared-address (generated-index-address top) nd))
                           (list "title" (if foot? #f (gentext "index" nd))))
                (h "span" '(("class" "way"))
                  (literal (gentext "html-next" nd))
                  (h "span" '(("class" "arrow") ("aria-hidden" "true")) (literal " \U-2192;")))
                (if foot?
                    (h "span" '(("class" "to")) (literal (gentext "index" nd)))
                    (empty-sosofo)))
              (step "next" behind nd foot? "\U-2192;" "html-next"))))))

;; One of them: an arrow, the word, and at the foot the title of the page
;; it leads to. A place without a link where there is no such page, so
;; the others stand where they always stand.
(define (step how to nd titled? arrow word)
  (if (node-list-empty? to)
      (h "span" (list (list "class" how)))
      (h "a" (list (list "rel" how)
                   (list "class" how)
                   (list "href" (address-of to nd))
                   (list "title" (if titled? #f (title-text to))))
        (h "span" '(("class" "way"))
          (if (and arrow (not (equal? how "next")))
              (h "span" '(("class" "arrow") ("aria-hidden" "true")) (literal arrow " "))
              (empty-sosofo))
          (literal (gentext word nd))
          (if (and arrow (equal? how "next"))
              (h "span" '(("class" "arrow") ("aria-hidden" "true")) (literal " " arrow))
              (empty-sosofo)))
        (if titled?
            (h "span" '(("class" "to")) (short-line to))
            (empty-sosofo)))))

;; -------------------------------------------- what stands under the text

(define (page-foot nd)
  (if (or %html-foot-steps% %html-foot-text%)
      (hb "footer" '(("class" "page-foot"))
        (line-end)
        (if %html-foot-steps% (steps nd #t) (empty-sosofo))
        (if %html-foot-text%
            (hb "p" '(("class" "foot-text")) (literal %html-foot-text%))
            (empty-sosofo)))
      (empty-sosofo)))

;; -------------------------------------------------------------- footnotes

;; A footnote is called by its number where it stands, and what it holds
;; stands at the end of its page -- of a table, under the table --, with
;; a way back to where it was called. The number is a link there.
(define %html-tables% '("table" "informaltable"))

;; The footnotes of a page: those of its element that are on no page
;; under it and in no table.
(define (notes-on nd)
  (let loop ((nl (select-elements (descendants nd) "footnote")) (out (empty-node-list)))
    (if (node-list-empty? nl)
        out
        (loop (node-list-rest nl)
              (let ((note (node-list-first nl)))
                (if (and (not (inside? note %html-tables%))
                         (node-list=? (page-of-node note) nd)
                         (node-list=? (shown-node note) note))
                    (node-list out note)
                    out))))))

(define (page-notes nd)
  (note-list (notes-on nd) "footnotes" nd))

(define (table-notes table)
  (note-list (select-elements (descendants table) "footnote") "footnotes table-notes" table))

(define (note-list notes class owner)
  (if (node-list-empty? notes)
      (empty-sosofo)
      (hb "section" (list (list "class" class)
                          (list "role" "doc-endnotes")
                          (list "aria-label" (gentext "notes" owner)))
        (line-end)
        (hb "ol" '()
          (line-end)
          (let loop ((rest notes) (out (empty-sosofo)))
            (if (node-list-empty? rest)
                out
                (loop (node-list-rest rest)
                      (sosofo-append out (note-text (node-list-first rest))))))))))

;; What a footnote holds, as an item of that list: its number is the
;; item's, and behind its text stands the way back.
(define (note-text note)
  (hb "li" (list (list "id" (name-of note))
                 (list "class" "footnote")
                 (list "value" (footnote-number note))
                 (list "lang" (language-tag (said-language-string note))))
    (process-node-list (children note))
    (h "a" (list (list "class" "footnote-back")
                 (list "href" (string-append "#" (note-call-name note)))
                 (list "role" "doc-backlink")
                 (list "aria-label" (gentext "html-footnote-back" note)))
      (literal "\U-21A9;"))))

;; The name of the place a footnote is called at.
(define (note-call-name note)
  (free-name (string-append (name-of note) "-call")))

(define (note-call note id?)
  (h "sup" '(("class" "footnote-call"))
    (h "a" (list (list "id" (if id? (note-call-name note) #f))
                 (list "href" (string-append (page-file (page-of-node note)) "#" (name-of note)))
                 (list "role" "doc-noteref"))
      (literal (footnote-number note)))))

(element footnote (note-call (current-node) #t))

(element footnoteref
  (let ((to (target-of (attr "linkend"))))
    (if (and (not (node-list-empty? to)) (equal? (gi to) "footnote"))
        (note-call to #f)
        (h "sup" '(("class" "footnote-call")) (literal (gentext "xref-missing"))))))

;; No link of HTML has its address in a footnote: the link leads there.
(define (links-noted?) #f)
(define (noted-link? nd) #f)

;; ----------------------------------------------------------- directories

;; What is written, in the directory the pages are to lie in
;; (%html-dir%): each part of its path is made where it is not there. A
;; path that begins with a slash is one from the top of the file system,
;; and is taken as it is.
(define (in-directory path content)
  (let loop ((parts (reverse (path-parts path))) (out content))
    (if (null? parts)
        (if (and path (starts-with? path "/"))
            (make directory path: "/" out)
            out)
        (loop (cdr parts) (make directory path: (car parts) out)))))

(define (path-parts path)
  (if (not path)
      '()
      (let loop ((i 0) (from 0) (out '()))
        (cond ((= i (string-length path))
               (reverse (if (> i from) (cons (substring path from i) out) out)))
              ((equal? (string-ref path i) #\/)
               (loop (+ i 1) (+ i 1) (if (> i from) (cons (substring path from i) out) out)))
              (else (loop (+ i 1) from out))))))

;; ------------------------------------------------------------- the root

;; The document: the page of its element, with every page under it
;; written where it is met, and the files that lie beside the pages --
;; the style sheet, the script of the search and what it searches, and
;; the pictures the document shows (html-media.dsl).
(root
  (let ((top (node-property 'document-element (current-node) default: (empty-node-list))))
    (cond
      ((node-list-empty? top) (empty-sosofo))
      ;; (only the list of the pages is asked for)
      (%html-pages-list%
       (in-directory %html-dir%
         (make entity
           system-id: %html-pages-list%
           (pages-listed top))))
      (else
        (in-directory %html-dir%
          (sosofo-append
            (html-page top
              (sosofo-append
                (process-node-list top)
                (if (and (index-generated? top) (one-page? top))
                    (generated-index-section top)
                    (empty-sosofo))))
            (if (and (index-generated? top) (not (one-page? top)))
                (generated-index-page top)
                (empty-sosofo))
            (if %html-css-file%
                (make entity
                  system-id: %html-css-file%
                  (make formatting-instruction data: %html-css-text%))
                (empty-sosofo))
            (if (search? top)
                (sosofo-append
                  (make entity
                    system-id: %html-search-script%
                    (make formatting-instruction data: %html-script-text%))
                  (make entity
                    system-id: (suffixed %html-search-data%)
                    (search-data top)))
                (empty-sosofo))
            (media-copies top)))))))

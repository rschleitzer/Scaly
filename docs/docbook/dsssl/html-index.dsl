;; html-index.dsl -- the index of the HTML pages, and what the search of
;; every page looks through.
;;
;; The entries are those of filing.dsl, in its order: the index of the
;; printed pages and this one are made of the same lists. Where a
;; printed index says the number of a page, this one says the PLACE: the
;; title of the nearest section or chapter the term stands in, as a link
;; to the term itself. A term that stands twice in a section has that
;; section once; a range leads to where it begins; a term that says it
;; is the one to read first (significance) stands first, strong; what an
;; entry refers to (see, see also) leads to that entry.
;;
;;   T
;;   tides  The Moon and the Sea, Spring Tides
;;     neap  Neap Tides
;;     see also moon
;;
;; The same entries are written into a file of their own as a script
;; that sets one variable (%html-search-data%), with the titles of the
;; chapters and sections behind them (%html-search-titles%): the box at
;; the head of every page looks through it. It is a script and no data
;; to be fetched, because a page read from a disk may load a script and
;; may fetch nothing.

;; ------------------------------------------------------------ the entries

;; Has the document index terms that are filed?
(define (indexed? top)
  (let loop ((nl (select-elements (descendants top) "indexterm")))
    (cond ((node-list-empty? nl) #f)
          ((and (not (equal? (attr "class" (node-list-first nl)) "endofrange"))
                (not (node-list-empty? (first-child (node-list-first nl) "primary"))))
           #t)
          (else (loop (node-list-rest nl))))))

;; Is there something to search in this document?
(define (search? top)
  (and %html-search%
       (or %html-search-titles% (indexed? top))
       #t))

;; The index the pages lead to: the first index or setindex of the
;; document that is made of the index terms or holds entries -- found
;; where indexes stand, among the children of sets, books and parts. An
;; empty list where the document has none.
(define (index-page top)
  (let loop ((nl (children top)))
    (if (node-list-empty? nl)
        (empty-node-list)
        (let* ((nd (node-list-first nl))
               (g (gi nd)))
          (cond ((member g '("index" "setindex")) nd)
                ((member g '("set" "book" "part"))
                 (let ((in (index-page nd)))
                   (if (node-list-empty? in) (loop (node-list-rest nl)) in)))
                (else (loop (node-list-rest nl))))))))

;; Is an index page MADE for this document: it has index terms that are
;; filed, no index or setindex of its own, and the parameter names the
;; page (%html-generated-index%)?
(define (index-generated? top)
  (and %html-generated-index%
       (indexed? top)
       (node-list-empty? (index-page top))
       #t))

;; Is the document one page? (The index that is made is its last
;; section then, and a page of its own else.)
(define (one-page? top)
  (node-list-empty? (next-page top)))

;; The name the index that is made has on its page, and the address
;; that leads to it from the directory of the pages.
(define (generated-index-name)
  (free-name %html-generated-index%))

(define (generated-index-address top)
  (if (one-page? top)
      (string-append (page-file top) "#" (generated-index-name))
      (file-of %html-generated-index% #f)))

;; Is this element an index of the document's own?
(define (index-element? nd)
  (if (member (gi nd) '("index" "setindex")) #t #f))

;; What the names of the entries and letters of an index begin with:
;; the name of the index -- of the one that is made (said of the element
;; of the document), its own.
(define (index-name index)
  (if (index-element? index) (name-of index) (generated-index-name)))

;; The setindex a set has among its own children; an empty list where
;; it has none.
(define (set-index set)
  (let loop ((nl (children set)))
    (cond ((node-list-empty? nl) (empty-node-list))
          ((equal? (gi (node-list-first nl)) "setindex") (node-list-first nl))
          (else (loop (node-list-rest nl))))))

;; The index a page leads to. In any document but a set it is the
;; document's (index-page). In a set of books it is the index of the
;; book the page is in, where that book has one; else the setindex of
;; the nearest set around the page that has one; else none -- the index
;; of ANOTHER book is not this page's. An empty list where there is
;; none.
(define (index-for top nd)
  (if (equal? (gi top) "set")
      (let* ((book (book-of nd))
             (own (if book (index-page book) (empty-node-list))))
        (if (node-list-empty? own)
            (let loop ((at (if (equal? (gi nd) "set") nd (ancestor-named nd '("set")))))
              (cond ((node-list-empty? at) (empty-node-list))
                    ((not (node-list-empty? (set-index at))) (set-index at))
                    (else (loop (ancestor-named at '("set"))))))
            own))
      (index-page top)))

;; The indexes a page of a set names where it leads to none of its own:
;; a page of the set itself (its first page), in a set without a
;; setindex -- the index of each of its books that has one, in their
;; order. An empty list for any other page.
(define (indexes-under top nd)
  (if (and (equal? (gi nd) "set") (node-list-empty? (index-for top nd)))
      (let loop ((books (books-of nd)) (out (empty-node-list)))
        (if (node-list-empty? books)
            out
            (loop (node-list-rest books) (node-list out (index-page (node-list-first books))))))
      (empty-node-list)))

;; The address of the index a page leads to, from that page: of its
;; own (index-for), else of the one that is made; #f where there is
;; none.
(define (index-address top nd)
  (let ((index (index-for top nd)))
    (cond ((not (node-list-empty? index)) (address-of index nd))
          ((index-generated? top) (shared-address (generated-index-address top) nd))
          (else #f))))

;; The entries of a scope, each a tree of what is filed under it:
;;
;;   (term part own under)
;;
;; `term` is the index term to take the text of the part from (0 the
;; primary, 1, 2) -- the first of the line's terms that marks its text
;; up, filing.dsl's shown-term --, `own` the entries of filing.dsl that end at this part
;; -- their places are this line's --, `under` the trees of the next
;; part.
(define (index-trees scope type)
  (map (lambda (groups) (car (trees-of groups 0)))
       (by-primary (grouped (arranged (index-entries scope type) 0)))))

(define (part-text entry part)
  (key-text (list-ref entry part)))

(define (trees-of groups part)
  (map (lambda (same)
         (list (shown-term (apply append same) (part-name part))
               part
               (apply append (ending-at same part #t))
               (if (= part 2) '() (trees-of (ending-at same part #f) (+ part 1)))))
       (same-part groups part)))

;; The groups whose term ends at this part (ends? #t), and those that go
;; on under it.
(define (ending-at groups part ends?)
  (let loop ((rest groups) (out '()))
    (if (null? rest)
        (reverse out)
        (loop (cdr rest)
              (if (equal? ends? (or (= part 2) (equal? (part-text (car (car rest)) (+ part 1)) "")))
                  (cons (car rest) out)
                  out)))))

;; Groups, those of one text of this part together: a list of lists.
(define (same-part groups part)
  (let loop ((rest groups) (run '()) (out '()))
    (cond ((null? rest) (reverse (if (null? run) out (cons (reverse run) out))))
          ((or (null? run)
               (equal? (part-text (car (car rest)) part) (part-text (car (car run)) part)))
           (loop (cdr rest) (cons (car rest) run) out))
          (else (loop (cdr rest) (list (car rest)) (cons (reverse run) out))))))

(define (part-name part)
  (case part ((0) "primary") ((1) "secondary") (else "tertiary")))

(define (tree-term tree) (car tree))
(define (tree-part tree) (cadr tree))
(define (tree-own tree) (caddr tree))
(define (tree-under tree) (cadddr tree))

;; ------------------------------------------------------------- the places

;; The element a place of the index is named by: the nearest of
;; %html-index-places% at or above a node, else the element of the
;; document.
(define (index-place nd)
  (let loop ((n nd))
    (cond ((member (gi n) %html-index-places%) n)
          ((top-element? n) n)
          (else (loop (parent n))))))

;; What a term leads to: the elements it names (zone); nothing where it
;; only refers to another entry; else itself -- of a range, where it
;; begins. A list of nodes.
(define (term-leads-to term)
  (let ((zone (split-names (attr "zone" term))))
    (cond ((not (null? zone))
           (let loop ((ids zone) (out '()))
             (if (null? ids)
                 (reverse out)
                 (loop (cdr ids)
                       (let ((to (target-of (car ids))))
                         (if (node-list-empty? to) out (cons to out)))))))
          ((not (node-list-empty? (first-child term "see"))) '())
          (else (list term)))))

(define (preferred? term)
  (equal? (attr "significance" term) "preferred"))

;; The places of the entries of one line: a list of (to place
;; preferred?), each place once -- that of a preferred term first.
(define (places-of entries)
  (let loop ((rest (append (terms-of entries #t) (terms-of entries #f))) (out '()))
    (if (null? rest)
        (reverse out)
        (loop (cdr rest)
              (let places ((tos (term-leads-to (car rest))) (out out))
                (if (null? tos)
                    out
                    (places (cdr tos)
                            (let ((place (index-place (car tos))))
                              (if (place-said? place out)
                                  out
                                  (cons (list (car tos) place (preferred? (car rest))) out))))))))))

(define (terms-of entries preferred)
  (let loop ((rest entries) (out '()))
    (if (null? rest)
        (reverse out)
        (loop (cdr rest)
              (if (equal? preferred (preferred? (cadddr (car rest))))
                  (cons (cadddr (car rest)) out)
                  out)))))

(define (place-said? place said)
  (cond ((null? said) #f)
        ((node-list=? place (cadr (car said))) #t)
        (else (place-said? place (cdr said)))))

;; What the entries of one line refer to (see, seealso), each text once:
;; a list of the elements that say it.
(define (references-of entries name)
  (let loop ((rest entries) (said '()) (out '()))
    (if (null? rest)
        (reverse out)
        (let* ((part (first-child (cadddr (car rest)) name))
               (text (if (node-list-empty? part) "" (squeezed (data part)))))
          (if (or (equal? text "") (member text said))
              (loop (cdr rest) said out)
              (loop (cdr rest) (cons text said) (cons part out)))))))

;; The book a node is in, where the document is a set of books: said
;; with a place, so that two chapters of one title are told apart. #f in
;; any other document.
(define (book-of nd)
  (if (equal? (gi (document-element nd)) "set")
      (let ((book (ancestor-named nd '("book"))))
        (if (node-list-empty? book)
            (if (equal? (gi nd) "book") nd #f)
            book))
      #f))

;; ----------------------------------------------------------- the index

;; The name an entry of the index has on its page: the name of the index
;; and the number of the entry among its entries.
(define (entry-name index n)
  (string-append (index-name index) "-entry-" (number->string n)))

(define (letter-name index head)
  (string-append (index-name index) "-"
                 (cond ((equal? head "") "symbols")
                       ((equal? head "0") "numbers")
                       (else head))))

(define (letter-word index head)
  (cond ((equal? head "") (gentext "index-symbols" index))
        ((equal? head "0") (gentext "index-numbers" index))
        (else head)))

(define (tree-head tree)
  (key-head (car (car (tree-first tree)))))

;; (the first entry of filing.dsl in a tree: its keys say the letter)
(define (tree-first tree)
  (if (null? (tree-own tree))
      (tree-first (car (tree-under tree)))
      (list (car (tree-own tree)))))

;; The letters the entries stand under, in their order, each once.
(define (heads-of trees)
  (let loop ((rest trees) (out '()))
    (cond ((null? rest) (reverse out))
          ((and (not (null? out)) (equal? (tree-head (car rest)) (car out)))
           (loop (cdr rest) out))
          (else (loop (cdr rest) (cons (tree-head (car rest)) out))))))

;; The index of this element, made of the index terms: a line of the
;; letters to jump by, and under each letter its entries. (Of an index
;; of the document's own; of the document itself, where the index is
;; made for it: every term of it, the letters `level` deep.)
(define (index-made index #!optional (level (+ 1 (heading-level-of index))))
  (let* ((trees (if (index-element? index)
                    (index-trees (index-scope index) (attr-text "type" index))
                    (index-trees index #f)))
         (heads (heads-of trees)))
    (if (null? trees)
        (empty-sosofo)
        (sosofo-append
          (hb "nav" (list (list "class" "index-letters")
                          (list "aria-label" (gentext "html-letters" index)))
            (let loop ((rest heads) (out (empty-sosofo)))
              (if (null? rest)
                  out
                  (loop (cdr rest)
                        (sosofo-append out
                          (h "a" (list (list "href" (string-append "#" (letter-name index (car rest)))))
                            (literal (letter-word index (car rest))))
                          (literal " "))))))
          (let letters ((rest trees) (n 1) (out (empty-sosofo)))
            (if (null? rest)
                out
                (let* ((head (tree-head (car rest)))
                       (count (let same ((more rest) (k 0))
                                (if (and (not (null? more)) (equal? (tree-head (car more)) head))
                                    (same (cdr more) (+ k 1))
                                    k))))
                  (letters (list-tail rest count)
                           (+ n count)
                           (sosofo-append out
                             (hb "div" '(("class" "index-letter"))
                               (hb (string-append "h" (number->string (if (> level 6) 6 level)))
                                   (list (list "id" (letter-name index head)))
                                 (literal (letter-word index head)))
                               (hb "ul" '(("class" "index-entries"))
                                 (line-end)
                                 (let entries ((more rest) (k 0) (made (empty-sosofo)))
                                   (if (= k count)
                                       made
                                       (entries (cdr more)
                                                (+ k 1)
                                                (sosofo-append made
                                                  (index-line (car more) index trees (+ n k)))))))))))))))))

;; One line of the index and the lines under it: the text of the part,
;; its places, what it refers to.
(define (index-line tree index trees n)
  (let* ((part (tree-part tree))
         (own (tree-own tree))
         (places (places-of own)))
    (hb "li" (list (list "id" (if n (entry-name index n) #f)))
      (h "span" (list (list "class" (part-name part)))
        (with-mode again
          (process-node-list (children (first-child (tree-term tree) (part-name part))))))
      (if (null? places)
          (empty-sosofo)
          (h "span" '(("class" "places"))
            (let loop ((rest places) (first? #t) (out (empty-sosofo)))
              (if (null? rest)
                  out
                  (loop (cdr rest)
                        #f
                        (sosofo-append out
                          (literal (if first? " " ", "))
                          (place-link (car rest) index)))))))
      (references-made own "see" "index-see" index trees)
      (references-made own "seealso" "index-seealso" index trees)
      (if (null? (tree-under tree))
          (empty-sosofo)
          (hb "ul" '()
            (line-end)
            (let loop ((rest (tree-under tree)) (out (empty-sosofo)))
              (if (null? rest)
                  out
                  (loop (cdr rest)
                        (sosofo-append out (index-line (car rest) index trees #f))))))))))

;; A place: the title of the section a term stands in, leading to the
;; term; in the index of a set the book before it.
(define (place-link place index)
  (let* ((to (car place))
         (book (if (member (gi index) '("setindex" "set")) (book-of to) #f))
         (link (h "a" (list (list "href" (address-of to)))
                 (if book
                     (sosofo-append
                       (h "span" '(("class" "book")) (short-title-again book))
                       (if (node-list=? book (cadr place))
                           (empty-sosofo)
                           (literal ": ")))
                     (empty-sosofo))
                 (if (and book (node-list=? book (cadr place)))
                     (empty-sosofo)
                     (title-again (cadr place))))))
    (if (caddr place) (h "strong" '() link) link)))

;; "; see moon" -- what the entries refer to, each a link to the entry
;; of that word where the index has one.
(define (references-made entries name word index trees)
  (let loop ((rest (references-of entries name)) (out (empty-sosofo)))
    (if (null? rest)
        out
        (loop (cdr rest)
              (sosofo-append out
                (h "span" '(("class" "refers"))
                  (literal "; ")
                  (h "i" '() (literal (gentext word index) " "))
                  (let ((n (entry-number-of (squeezed (data (car rest))) trees))
                        (text (with-mode again (process-node-list (children (car rest))))))
                    (if n
                        (h "a" (list (list "href" (string-append "#" (entry-name index n)))) text)
                        text))))))))

;; The number of the entry whose primary reads so; #f where none does.
(define (entry-number-of text trees)
  (let loop ((rest trees) (n 1))
    (cond ((null? rest) #f)
          ((equal? (squeezed (data (first-child (tree-term (car rest)) "primary"))) text) n)
          (else (loop (cdr rest) (+ n 1))))))

;; ------------------------------------------------------------- the box

;; The box of the search at the head of a page. As the page is written
;; it is a link to the index the page leads to (index-for: in a set the
;; index of the page's own book) -- to the first page, where there is
;; none --, and that is what it stays without scripts; the script of the
;; search (%html-search-script%) makes the box of it, and offers that
;; index while nothing is typed (data-index: its address from the page).
(define (search-box nd top)
  (let ((index (index-for top nd))
        (address (index-address top nd))
        (book (book-of nd)))
    (hb "div" (list (list "class" "search")
                    (list "data-source" (shared-address (suffixed %html-search-data%) nd))
                    (list "data-index" address)
                    ;; (the book the page is of, in a set: what is found
                    ;; in it stands first)
                    (list "data-book" (if book (book-number nd (books-of top)) #f))
                    (list "data-label" (gentext (if (indexed? top) "html-search-index" "html-search") nd)))
      (h "a" (list (list "href" (if address address (address-of top nd))))
        (literal (cond ((not address) (gentext "contents" nd))
                       ((node-list-empty? index) (gentext "index" nd))
                       (else (bare-title-text index))))))))

;; The books of a set, in their order -- those of a set in it among
;; them; an empty list in any other document. (Found among the children
;; of sets: a walk through all that a set holds, for every page, costs
;; more than the pages.)
(define (books-of top)
  (if (equal? (gi top) "set")
      (let loop ((nl (children top)) (out (empty-node-list)))
        (cond ((node-list-empty? nl) out)
              ((equal? (gi (node-list-first nl)) "book")
               (loop (node-list-rest nl) (node-list out (node-list-first nl))))
              ((equal? (gi (node-list-first nl)) "set")
               (loop (node-list-rest nl) (node-list out (books-of (node-list-first nl)))))
              (else (loop (node-list-rest nl) out))))
      (empty-node-list)))

;; ----------------------------------------------- the index that is made

;; The index made for a document that has none: as the last section of
;; a document of one page ...
(define (generated-index-section top)
  (hb "section" (list (list "class" "index generated") (list "id" (generated-index-name)))
    (line-end)
    (hb "h2" '(("class" "title")) (literal (gentext "index" top)))
    (index-made top 3)))

;; The same page in the other languages (%html-alternates%): the page
;; has no element, so it is named by hand, as its links are.
(define (generated-index-alternates top)
  (if (null? %html-alternates%)
      '()
      (alternates-there "" %html-generated-index% #f top)))

;; ... and else as a page of its own behind the last one, in the
;; directory of the pages: with what stands around the text of every
;; page, the way back to the last page and up to the first.
(define (generated-index-page top)
  (let ((word (gentext "index" top))
        (last (last-page-in top)))
    (make entity
      system-id: (file-of %html-generated-index% #f)
      (make document-type name: "html")
      (hb "html" (list (list "lang" (page-language top)))
        (line-end)
        (hb "head" '()
          (line-end)
          (void "meta" '(("charset" "utf-8")))
          (line-end)
          (void "meta" '(("name" "viewport") ("content" "width=device-width, initial-scale=1")))
          (line-end)
          (hb "title" '() (literal word " \U-2013; " (bare-title-text top)))
          (void "meta" '(("name" "generator") ("content" "dazy stylesheets for DocBook, dazzle")))
          (line-end)
          (page-styles top)
          (void "link" (list (list "rel" "home") (list "href" (address-of top top)) (list "title" (title-text top))))
          (line-end)
          (void "link" (list (list "rel" "prev") (list "href" (address-of last top)) (list "title" (title-text last))))
          (line-end)
          (alternate-links (generated-index-alternates top))
          (page-scripts top top))
        (hb "body" '(("class" "page index"))
          (line-end)
          (hb "header" '(("class" "page-top"))
            (line-end)
            (hb "a" (list (list "class" "skip") (list "href" (string-append "#" (main-id top))))
              (literal (gentext "html-skip" top)))
            (if %html-trail%
                (hb "nav" (list (list "class" "trail") (list "aria-label" (gentext "html-trail" top)))
                  (h "ol" '()
                    (h "li" '() (h "a" (list (list "href" (address-of top top))) (short-line top)))
                    (h "li" '() (h "span" '(("aria-current" "page")) (literal word)))))
                (empty-sosofo))
            (if (search? top) (search-box top top) (empty-sosofo))
            (hb "nav" (list (list "class" "page-steps") (list "aria-label" (gentext "html-pages" top)))
              (step "prev" last top #f "\U-2190;" "html-previous")
              (step "up" top top #f "\U-2191;" "html-up")
              (step "next" (empty-node-list) top #f "\U-2192;" "html-next"))
            (language-switch (generated-index-alternates top) top)
            ($html-page-top$ top))
          (hb "main" (list (list "id" (main-id top)))
            (line-end)
            (hb "section" (list (list "class" "index generated") (list "id" (generated-index-name)))
              (line-end)
              (hb "h1" '(("class" "title")) (literal word))
              (index-made top 2)))
          (if (or %html-foot-steps% %html-foot-text%)
              (hb "footer" '(("class" "page-foot"))
                (line-end)
                (if %html-foot-steps%
                    (hb "nav" (list (list "class" "page-steps foot") (list "aria-label" (gentext "html-pages" top)))
                      (step "prev" last top #t "\U-2190;" "html-previous")
                      (step "next" (empty-node-list) top #t "\U-2192;" "html-next"))
                    (empty-sosofo))
                (if %html-foot-text%
                    (hb "p" '(("class" "foot-text")) (literal %html-foot-text%))
                    (empty-sosofo)))
              (empty-sosofo)))))))

;; ------------------------------------------------------------- the data

(define (script-text #!rest strings)
  (make formatting-instruction data: (apply string-append strings)))

;; A list of strings as a script writes an array of them.
(define (script-strings strings)
  (string-append "[" (joined (map script-string strings) ",") "]"))

;; What the search looks through. One variable is set to
;;
;;   words    what the box says, in the language of the document
;;   letters  the alphabet of filing.dsl: the letters that share a place,
;;            so that what is typed is compared as the index is filed
;;   signs    the signs a term is filed without
;;   index    the address of the index, and the beginning of the names
;;            of its entries
;;   books    the titles of the books of a set
;;   kinds    what marks a text up, as "element.class" (below)
;;   entries  [text, places, see, see also, entries under it, marks]
;;   titles   [label, title, address, book, marks]
;;
;; with a place as [title, address, book, preferred]. `marks` is there
;; where the document marks something up in the text -- an identifier, a
;; key --: from, to and kind of each stretch, one after the other, `kind`
;; a number into `kinds`. What is looked for is looked for in the text;
;; the marks are for the eye.
(define (search-data top)
  (let* ((index (index-page top))
         (scope (if (node-list-empty? index) top (index-scope index)))
         (trees (if (indexed? top)
                    (index-trees top #f)
                    '()))
         (books (books-of top)))
    (sosofo-append
      (script-text "window.dazyIndex = {")
      (line-end)
      (script-text
        "words: {"
        "index: " (script-string (gentext "index" top))
        ", titles: " (script-string (gentext "html-search-titles" top))
        ", none: " (script-string (gentext "html-search-none" top))
        ", more: " (script-string (gentext "html-search-more" top))
        ", moreBook: " (script-string (gentext "html-search-more-book" top))
        ", see: " (script-string (gentext "index-see" top))
        ", seealso: " (script-string (gentext "index-seealso" top))
        ", results: " (script-string (gentext "html-search-results" top))
        "},")
      (line-end)
      (script-text "letters: " (script-strings (search-letters)) ",")
      (line-end)
      (script-text "signs: " (script-string (list->string %index-signs%)) ",")
      (line-end)
      (script-text "byLetters: " (if %index-file-by-letters% "true" "false") ",")
      (line-end)
      (script-text
        "kinds: "
        ;; (and behind them the one kind that is another in a line of
        ;; the index than in the text: a command, kind-of)
        (script-string
          (string-append
            (joined (map (lambda (pair) (string-append (cadr pair) "." (car pair))) %html-line-names%) " ")
            " code.command"))
        ",")
      (line-end)
      (script-text
        "index: "
        (cond ((and (not (node-list-empty? index))
                    (index-made? index)
                    (node-list=? (index-scope index) top)
                    (not (attr-text "type" index)))
               (script-strings (list (address-of index)
                                     (string-append (way "" (dir-of index)) (page-file (page-of-node index))
                                                    "#" (name-of index) "-entry-"))))
              ((index-generated? top)
               (script-strings (list (generated-index-address top)
                                     (string-append (if (one-page? top)
                                                        (page-file top)
                                                        (generated-index-address top))
                                                    "#" (generated-index-name) "-entry-"))))
              (else "null"))
        ",")
      (line-end)
      (script-text "most: [" (number->string %html-search-entries%) "," (number->string %html-search-titles-shown%)
                   "," (number->string %html-search-other-books%) "],")
      (line-end)
      ;; (how a name is broken where its line ends: the characters a
      ;; line may end behind and before, the letters on either side, the
      ;; characters a browser ends a line behind by itself, and the
      ;; elements that are names)
      (script-text
        "wrap: "
        (if %name-wrap%
            (string-append
              "["
              (script-string (name-after)) ","
              (script-string (name-before)) ","
              (number->string (if %name-wrap-min% %name-wrap-min% 0)) ","
              (script-string (list->string %html-name-held%)) ","
              (script-string
                (joined (let loop ((rest (append (map car %html-line-names%) '("command"))) (out '()))
                          (cond ((null? rest) (reverse out))
                                ((name-kind? (car rest)) (loop (cdr rest) (cons (car rest) out)))
                                (else (loop (cdr rest) out))))
                        " "))
              "]")
            "null")
        ",")
      (line-end)
      (script-text "title: " (script-string (bare-title-text top)) ",")
      (line-end)
      (script-text
        "books: "
        (script-strings (let loop ((nl books) (out '()))
                          (if (node-list-empty? nl)
                              (reverse out)
                              (loop (node-list-rest nl) (cons (bare-title-text (node-list-first nl)) out)))))
        ",")
      (line-end)
      ;; (and where the first page of each book lies)
      (script-text
        "bookPages: "
        (script-strings (let loop ((nl books) (out '()))
                          (if (node-list-empty? nl)
                              (reverse out)
                              (loop (node-list-rest nl) (cons (address-of (node-list-first nl)) out)))))
        ",")
      (line-end)
      (script-text "entries: [")
      (line-end)
      (let loop ((rest trees) (out (empty-sosofo)))
        (if (null? rest)
            out
            (loop (cdr rest)
                  (sosofo-append out
                    (script-text (script-entry (car rest) books) (if (null? (cdr rest)) "" ","))
                    (line-end)))))
      (script-text "],")
      (line-end)
      (script-text "titles: [")
      (line-end)
      (if %html-search-titles%
          (script-titles top books)
          (empty-sosofo))
      (script-text "]")
      (line-end)
      (script-text "};")
      (line-end))))

;; The alphabet as the search folds by it: for each place the letters
;; that share it, small and capital, the plain small one first.
(define (search-letters)
  (let loop ((groups (cdr %index-alphabet%)) (out '()))
    (if (null? groups)
        (reverse out)
        (loop (cdr groups) (cons (apply string-append (car groups)) out)))))

(define (book-number nd books)
  (let ((book (book-of nd)))
    (if book
        (let loop ((nl books) (k 0))
          (cond ((node-list-empty? nl) "null")
                ((node-list=? (node-list-first nl) book) (number->string k))
                (else (loop (node-list-rest nl) (+ k 1)))))
        "null")))

;; An entry as the script reads it.
(define (script-entry tree books)
  (let* ((own (tree-own tree))
         (term (tree-term tree))
         (part (first-child term (part-name (tree-part tree)))))
    (string-append
      "["
      (script-string (text-of part))
      ",["
      (joined (map (lambda (place)
                     (string-append
                       "["
                       (script-string (bare-title-text (cadr place)))
                       ","
                       (script-string (address-of (car place)))
                       (if (or (caddr place) (book-of (car place)))
                           (string-append "," (book-number (car place) books))
                           "")
                       (if (caddr place) ",1" "")
                       "]"))
                   (places-of own))
              ",")
      "],"
      (script-strings (map (lambda (nd) (text-of nd)) (references-of own "see")))
      ","
      (script-strings (map (lambda (nd) (text-of nd)) (references-of own "seealso")))
      ",["
      (joined (map (lambda (under) (script-entry under books)) (tree-under tree)) ",")
      "]"
      (let ((marks (script-marks part)))
        (if marks (string-append "," marks) ""))
      "]")))

;; What marks the text of a node up, for the script: the elements right
;; in it that HTML has an element of its own for (%html-line-names%: an
;; identifier, a key, a variable), each as where it begins and ends in
;; the text of the node as text-of gives it and its number in that list.
;; A list of (from to kind).
(define (marks-of nd)
  (let loop ((nl (children nd)) (before "") (out '()))
    (if (node-list-empty? nl)
        (reverse out)
        (let* ((c (node-list-first nl))
               (raw (cond ((not (gi c)) (data c))
                          ((member (gi c) %html-unsaid%) "")
                          (else (text-in c))))
               (kind (if (gi c) (kind-of c) #f))
               (now (string-append before raw)))
          (loop (node-list-rest nl)
                now
                (if kind
                    (let ((said (squeezed raw)))
                      (if (equal? said "")
                          out
                          ;; (the text up to here ends with what the
                          ;; element says, its white space squeezed alike)
                          (let ((to (string-length (squeezed now))))
                            (cons (list (- to (string-length said)) to kind) out))))
                    out))))))

;; The kind of an element: its number in %html-line-names%, and of a
;; command in a term of the index the one behind them all.
(define (kind-of nd)
  (if (command-in-index? nd)
      (length %html-line-names%)
      (kind-number (gi nd))))

(define (kind-number name)
  (let loop ((rest %html-line-names%) (k 0))
    (cond ((null? rest) #f)
          ((equal? (car (car rest)) name) k)
          (else (loop (cdr rest) (+ k 1))))))

;; ... as the script reads them: "[0,16,21]"; #f where nothing is marked
;; up.
(define (script-marks nd)
  (let ((marks (if (node-list-empty? nd) '() (marks-of nd))))
    (if (null? marks)
        #f
        (string-append
          "["
          (joined (map (lambda (mark)
                         (string-append (number->string (car mark)) ","
                                        (number->string (cadr mark)) ","
                                        (number->string (caddr mark))))
                       marks)
                  ",")
          "]"))))

;; The titles of what has a heading: of each its label, its title, its
;; address, and its book in a set.
(define (script-titles top books)
  (let loop ((nl (children top)) (out (empty-sosofo)))
    (if (node-list-empty? nl)
        out
        (let ((nd (node-list-first nl)))
          (loop (node-list-rest nl)
                (if (member (gi nd) %html-page-toc-names%)
                    (sosofo-append out
                      (if (or (not (node-list-empty? (title-of nd))) (equal? (gi nd) "refentry"))
                          (sosofo-append
                            (script-text
                              "["
                              (script-string (heading-prefix nd))
                              ","
                              (script-string (bare-title-text nd))
                              ","
                              (script-string (address-of nd))
                              (let ((marks (script-marks (title-of nd))))
                                (cond (marks (string-append "," (book-number nd books) "," marks))
                                      ((book-of nd) (string-append "," (book-number nd books)))
                                      (else "")))
                              "],")
                            (line-end))
                          (empty-sosofo))
                      (script-titles nd books))
                    out))))))

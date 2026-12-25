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
  (string-append (name-of index) "-entry-" (number->string n)))

(define (letter-name index head)
  (string-append (name-of index) "-"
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
;; letters to jump by, and under each letter its entries.
(define (index-made index)
  (let* ((trees (index-trees (index-scope index) (attr-text "type" index)))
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
                               (hb (string-append "h" (number->string (let ((level (+ 1 (heading-level-of index))))
                                                                        (if (> level 6) 6 level))))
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
         (book (if (equal? (gi index) "setindex") (book-of to) #f))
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
;; it is a link to the index -- to the first page, where the document
;; has no index --, and that is what it stays without scripts; the
;; script of the search (%html-search-script%) makes the box of it.
(define (search-box nd top)
  (let ((index (index-page top)))
    (hb "div" (list (list "class" "search")
                    (list "data-source" %html-search-data%)
                    (list "data-label" (gentext (if (indexed? top) "html-search-index" "html-search") nd)))
      (h "a" (list (list "href" (address-of (if (node-list-empty? index) top index))))
        (literal (if (node-list-empty? index)
                     (gentext "contents" nd)
                     (bare-title-text index)))))))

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
         (books (if (equal? (gi top) "set")
                    (select-elements (descendants top) "book")
                    (empty-node-list))))
    (sosofo-append
      (script-text "window.dazyIndex = {")
      (line-end)
      (script-text
        "words: {"
        "index: " (script-string (gentext "index" top))
        ", titles: " (script-string (gentext "html-search-titles" top))
        ", none: " (script-string (gentext "html-search-none" top))
        ", more: " (script-string (gentext "html-search-more" top))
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
        (if (and (not (node-list-empty? index))
                 (index-made? index)
                 (node-list=? (index-scope index) top)
                 (not (attr-text "type" index)))
            (script-strings (list (address-of index)
                                  (string-append (page-file (page-of-node index)) "#" (name-of index) "-entry-")))
            "null")
        ",")
      (line-end)
      (script-text "most: [" (number->string %html-search-entries%) "," (number->string %html-search-titles-shown%) "],")
      (line-end)
      (script-text
        "books: "
        (script-strings (let loop ((nl books) (out '()))
                          (if (node-list-empty? nl)
                              (reverse out)
                              (loop (node-list-rest nl) (cons (bare-title-text (node-list-first nl)) out)))))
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

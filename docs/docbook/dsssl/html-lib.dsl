;; html-lib.dsl -- what the rules for HTML are written with: an element
;; of HTML and its attributes, the name an element of the document has
;; in the pages, the page it stands on and the address that leads to it,
;; a text as a string.

;; --------------------------------------------------------------- elements

;; The attributes that say something: a list of (name value), those with
;; the value #f left out.
(define (said-attributes atts)
  (let loop ((rest atts) (out '()))
    (cond ((null? rest) (reverse out))
          ((cadr (car rest)) (loop (cdr rest) (cons (car rest) out)))
          (else (loop (cdr rest) out)))))

;; An element of HTML: its name, its attributes, what is in it.
(define (h name atts #!rest content)
  (make element
    gi: name
    attributes: (said-attributes atts)
    (apply sosofo-append content)))

;; The end of a line of the file. Between two blocks it is nothing on the
;; page, and a file of one line a megabyte long is read by nobody.
(define (line-end)
  (make formatting-instruction data: "
"))

;; The same element, and the line of the file ends behind it: for what
;; stands between blocks, never in a line of text.
(define (hb name atts #!rest content)
  (sosofo-append
    (make element
      gi: name
      attributes: (said-attributes atts)
      (apply sosofo-append content))
    (line-end)))

;; An element of HTML that has no content: br, img, meta, link, col.
(define (void name atts)
  (make empty-element gi: name attributes: (said-attributes atts)))

;; What an element of the document says to every element of HTML made of
;; it: its name in the pages where it has one (id), the name of the
;; DocBook element and its role as classes, its language, its direction.
(define (own-attributes #!optional (nd (current-node)) (more-classes #f))
  (list (list "id" (id-of nd))
        (list "class" (classes-of nd more-classes))
        (list "lang" (language-tag (said-language-string nd)))
        (list "dir" (attr-text "dir" nd))))

(define (classes-of nd more)
  (let ((role (attr-text "role" nd)))
    (string-append (gi nd)
                   (if role (string-append " " role) "")
                   (if more (string-append " " more) ""))))

;; "en_US" as HTML says a language: "en-US". #f for none.
(define (language-tag said)
  (if (and said (> (string-length said) 0))
      (list->string (map (lambda (c) (if (equal? c #\_) #\- c)) (string->list said)))
      #f))

;; The element of HTML for the current node, in a line of text ...
(define (el name #!rest content)
  (make element
    gi: name
    attributes: (said-attributes (own-attributes))
    (apply sosofo-append content)))

;; ... and between blocks.
(define (elb name #!rest content)
  (sosofo-append
    (make element
      gi: name
      attributes: (said-attributes (own-attributes))
      (apply sosofo-append content))
    (line-end)))

;; The same with more attributes, and with more classes.
(define (el-with name more #!rest content)
  (make element
    gi: name
    attributes: (said-attributes (append (own-attributes) more))
    (apply sosofo-append content)))

(define (elb-with name more #!rest content)
  (sosofo-append
    (make element
      gi: name
      attributes: (said-attributes (append (own-attributes) more))
      (apply sosofo-append content))
    (line-end)))

(define (elb-classed name classes #!rest content)
  (sosofo-append
    (make element
      gi: name
      attributes: (said-attributes (own-attributes (current-node) classes))
      (apply sosofo-append content))
    (line-end)))

;; ... with classes more and attributes more.
(define (elb-more name classes more #!rest content)
  (sosofo-append
    (make element
      gi: name
      attributes: (said-attributes (append (own-attributes (current-node) classes) more))
      (apply sosofo-append content))
    (line-end)))

;; A label before a title -- "Chapter 3. ", "Figure 2.1. " --, told apart
;; from the title for the style sheet; nothing where there is none.
(define (label-before prefix)
  (if (equal? prefix "")
      (empty-sosofo)
      (h "span" '(("class" "label")) (literal prefix))))

;; A span that is nothing but a place a link can lead to: for an element
;; that is nothing on the page and has a name. (empty-sosofo) for one
;; without.
(define (place-only #!optional (nd (current-node)))
  (if (id-of nd)
      (h "span" (list (list "id" (id-of nd)) (list "class" (gi nd))))
      (empty-sosofo)))

;; ------------------------------------------------------------------ names

;; The name of an element in the pages: its xml:id, else a name made of
;; where it stands under the nearest element that has one -- "tides" for
;; the chapter with that ID, "tides-section-2" for its second section,
;; "chapter-3-section-2" where nothing above has an ID. So a name stays
;; what it is when something is added elsewhere in the document. A made
;; name that happens to be an ID of the document gets a hyphen behind it.
(define (name-of nd)
  (let ((id (attr-text "xml:id" nd)))
    (if id
        id
        (free-name (let ((counted (if (member (gi nd) %html-counted%) (counted-name nd) #f)))
                     (if counted counted (made-name nd)))))))

;; What stands deep in the text and is linked to from far away -- an
;; index term, a footnote -- has a shorter name: that of the nearest
;; element with an ID around it and its number among those of its kind
;; in that element ("tides-indexterm-4"). #f where the way to that
;; element goes through another of its name -- a section without an ID
;; in a section with one --: the engine counts from the nearest element
;; of a name, and the name by the steps is right there.
(define %html-counted% '("indexterm" "footnote"))

(define (counted-name nd)
  (let loop ((n (parent nd)) (passed '()))
    (cond ((or (node-list-empty? n) (not (gi n))) #f)
          ((attr-text "xml:id" n)
           (if (member (gi n) passed)
               #f
               (string-append (attr-text "xml:id" n) "-" (gi nd) "-"
                              (number->string (cadr (element-number-list (list (gi n) (gi nd)) nd))))))
          (else (loop (parent n) (cons (gi n) passed))))))

(define (made-name nd)
  (let loop ((n nd) (steps ""))
    (let ((id (attr-text "xml:id" n))
          (up (parent n)))
      (cond ((and id (not (node-list=? n nd))) (string-append id steps))
            ((or (node-list-empty? up) (not (gi up)))
             (if (equal? steps "")
                 %html-root-name%
                 (substring steps 1 (string-length steps))))
            (else
             (loop up (string-append "-" (plain-name (gi n)) "-" (number->string (child-number n)) steps)))))))

;; (the name of an element with a prefix: "mml:math" as "mml-math")
(define (plain-name g)
  (list->string (map (lambda (c) (if (equal? c #\:) #\- c)) (string->list g))))

(define (free-name name)
  (if (node-list-empty? (element-with-id name))
      name
      (free-name (string-append name "-"))))

;; The elements that have a name in the pages though the document gives
;; them none: what the contents, a list of titles, the index, a footnote's
;; number or a term of a glossary lead to.
(define %html-named%
  '("set" "book" "part" "reference" "preface" "chapter" "appendix" "article"
    "topic" "glossary" "bibliography" "index" "setindex" "colophon"
    "dedication" "acknowledgements" "refentry" "toc"
    "section" "sect1" "sect2" "sect3" "sect4" "sect5" "simplesect"
    "refsection" "refsect1" "refsect2" "refsect3" "refsynopsisdiv"
    "refnamediv" "glossdiv" "bibliodiv" "indexdiv" "qandadiv"
    "figure" "table" "example" "equation" "procedure"
    "indexterm" "footnote" "glossentry" "callout"))

;; The id of the element of HTML made of a node; #f where it has none.
(define (id-of nd)
  (cond ((attr-text "xml:id" nd) (attr-text "xml:id" nd))
        ((member (gi nd) %html-named%) (name-of nd))
        (else #f)))

;; ------------------------------------------------------------------ pages

;; Is this the element of the document, the one nothing is around?
(define (top-element? nd)
  (let ((up (parent nd)))
    (or (node-list-empty? up) (not (gi up)))))

(define %html-section-names%
  '("section" "sect1" "sect2" "sect3" "sect4" "sect5"))

;; Has this element a page of its own? The element of the document has;
;; then what %html-page-elements% names, in a set, a book, a part or a
;; reference that has one; and the sections down to
;; %html-section-page-depth% of what has one.
(define (page? nd)
  (let ((g (gi nd)))
    (cond ((not g) #f)
          ((top-element? nd) #t)
          (%html-one-page% #f)
          ((member g %html-section-names%)
           (and (> %html-section-page-depth% 0)
                (<= (section-level nd) %html-section-page-depth%)
                (not (named? (parent nd) '("set" "book" "part" "reference")))
                (not (and %html-first-section-stays% (first-section? nd)))
                (page? (parent nd))))
          ((member g %html-page-elements%)
           (and (named? (parent nd) '("set" "book" "part" "reference"))
                (page? (parent nd))))
          (else #f))))

;; Is this the first section of what it stands in?
(define (first-section? nd)
  (let loop ((nl (node-list-reverse (preced nd))))
    (cond ((node-list-empty? nl) #t)
          ((member (gi (node-list-first nl)) %html-section-names%) #f)
          (else (loop (node-list-rest nl))))))

;; The element whose page a node is on.
(define (page-of-node nd)
  (let loop ((n nd))
    (cond ((page? n) n)
          ((node-list-empty? (parent n)) n)
          (else (loop (parent n))))))

;; The name of a page: that of the first page is a parameter, and so is
;; that of a book that has a directory of its own, the first page there;
;; every other has the name of its element -- and where that is the
;; first page's, the element's own name behind it ("index-index" for an
;; index with the ID "index").
(define (page-name nd)
  (if (or (top-element? nd) (book-dir? nd))
      %html-root-name%
      (let ((name (name-of nd)))
        (if (equal? (in-small name) (in-small %html-root-name%))
            (string-append name "-" (gi nd))
            name))))

;; The file of a page: its name -- in small letters where those are
;; asked for --, what stands before the ending of every name
;; (%html-name-suffix%), and the ending: that of the first page where it
;; has one of its own. (A stylesheet of one's own that names its pages
;; otherwise defines this again: every address is made with it.)
(define (page-file nd)
  (file-of (page-name nd) (or (top-element? nd) (book-dir? nd))))

(define (file-of name first?)
  (file-suffixed name first? %html-name-suffix%))

;; The same with what stands before the ending given: the file of a page
;; as a document of the same names says it whose pages have another
;; %html-name-suffix% (the same book in another language, in the same
;; directory).
(define (file-suffixed name first? suffix)
  (string-append (file-name name)
                 suffix
                 (if (and first? %html-root-ext%) %html-root-ext% %html-ext%)))

;; A name as the name of a file or of a directory: in small letters
;; where those are asked for (%html-small-names%).
(define (file-name name)
  (if %html-small-names% (in-small name) name))

;; The name of a file all pages of ONE document share, as it is written
;; (the file of the search): with %html-name-suffix% before its ending
;; -- "dazy-index.de.js" --, so that two documents in one directory have
;; each their own.
(define (suffixed file)
  (if (equal? %html-name-suffix% "")
      file
      (let loop ((i (- (string-length file) 1)))
        (cond ((< i 0) (string-append file %html-name-suffix%))
              ((equal? (string-ref file i) #\.)
               (string-append (substring file 0 i) %html-name-suffix% (substring file i (string-length file))))
              (else (loop (- i 1)))))))

;; A text in small letters, as far as the letters are those of the
;; names of files that differ only by them on some systems.
(define (in-small s)
  (list->string
    (map (lambda (c)
           (let loop ((rest %capitals%))
             (cond ((null? rest) c)
                   ((equal? (cdr (car rest)) c) (car (car rest)))
                   (else (loop (cdr rest))))))
         (string->list s))))

;; ------------------------------------------------------------ directories

;; Is this a book that has a directory of its own: a book of a set, where
;; the books of a set have (%html-book-dirs%) and the set is not one page?
(define (book-dir? nd)
  (and %html-book-dirs%
       (equal? (gi nd) "book")
       (equal? (gi (parent nd)) "set")
       (page? nd)))

;; The directory the page of a node lies in, under the directory of the
;; pages: the name of its book where that has one, "" for the directory
;; of the pages itself. (Only a set has more than one.)
(define (dir-of nd)
  (if (and %html-book-dirs% (gi nd) (equal? (gi (document-element nd)) "set"))
      (let loop ((n nd))
        (cond ((or (node-list-empty? n) (not (gi n))) "")
              ((book-dir? n) (file-name (name-of n)))
              (else (loop (parent n)))))
      ""))

;; The way from one directory of the pages to another, as the beginning
;; of an address: "", "tides/", "../", "../tides/".
(define (way from to)
  (cond ((equal? from to) "")
        ((equal? from "") (string-append to "/"))
        ((equal? to "") "../")
        (else (string-append "../" to "/"))))

;; The way from the page of a node up to the directory of the pages,
;; where the files lie that all pages share.
(define (way-up #!optional (nd (current-node)))
  (way (dir-of nd) ""))

;; Is this an address of its own -- one with a scheme ("https://..."),
;; one from the top of a host ("/fig/a.png"), a fragment --, which is
;; said as it is wherever a page lies?
(define (own-address? address)
  (or (starts-with? address "/")
      (starts-with? address "#")
      (let loop ((i 0))
        (cond ((= i (string-length address)) #f)
              ((equal? (string-ref address i) #\:) #t)
              ((equal? (string-ref address i) #\/) #f)
              (else (loop (+ i 1)))))))

;; The address of a file that lies in the directory of the pages -- the
;; style sheet, a script, a picture --, from the page of a node.
(define (shared-address address #!optional (nd (current-node)))
  (if (own-address? address)
      address
      (string-append (way-up nd) address)))

;; The address that leads to an element, from the page that is written
;; (`from`: a node on it, the current one where none is given): the file
;; of its page -- with the way to its directory where that is another --,
;; and behind a number sign its name where it is not the page's own
;; element. Every address is relative, so it is the same on a disk and
;; under any path of a server.
(define (address-of to #!optional (from (current-node)))
  (let* ((shown (named-node (shown-node to)))
         (page (page-of-node shown))
         (file (string-append (way (dir-of from) (dir-of page)) (page-file page))))
    (if (node-list=? page shown)
        file
        (string-append file "#" (name-of shown)))))

;; The element a link to a node leads to: the node, or -- where the node
;; is nothing on any page -- the nearest element around it that is
;; something.
(define %html-unshown%
  '("titleabbrev" "keywordset" "keyword" "subjectset" "subject"
    "subjectterm" "itermset" "cover" "extendedlink" "locator" "arc" "meta"
    "biblioid" "refmeta" "refmiscinfo" "colspec" "spanspec" "areaspec"
    "areaset" "area" "segtitle" "alt" "videodata" "audiodata" "textdata"
    "imagedata" "multimediaparam" "col" "colgroup"))

(define (shown-node nd)
  (let loop ((n nd))
    (cond ((top-element? n) n)
          ;; (the area of a listing is its mark beside the listing)
          ((and (equal? (gi n) "area")
                (attr-text "xml:id" n)
                (inside? n '("programlistingco" "screenco")))
           n)
          ((or (member (gi n) %html-unshown%)
               (and (equal? (gi n) "indexterm") (equal? (gi (parent n)) "glossentry"))
               (member (gi n) '("thead" "tbody" "tfoot" "row" "tr" "tgroup"))
               (and (equal? (gi n) "info")
                    (not (named? (parent n) '("set" "book" "article" "part" "reference"))))
               (and (equal? (gi (parent n)) "info")
                    (not (named? (parent (parent n)) '("set" "book" "article" "part" "reference")))
                    (not (member (gi n) '("title" "subtitle")))))
           (loop (parent n)))
          (else n))))

;; The nearest element at or around a node that says its name on its
;; page: one that has an ID, one of %html-named%, or a page's own.
(define (named-node nd)
  (let loop ((n nd))
    (cond ((or (page? n) (top-element? n) (id-of n)) n)
          (else (loop (parent n))))))

;; The pages right under a page, in the order of the document.
(define (pages-under nd)
  (let loop ((nl (children nd)) (out (empty-node-list)))
    (if (node-list-empty? nl)
        out
        (loop (node-list-rest nl)
              (if (page? (node-list-first nl))
                  (node-list out (node-list-first nl))
                  out)))))

;; The page behind a page, as a reader goes through them: the first
;; under it, else the next beside it, else the next beside what it is
;; in. An empty list behind the last.
(define (next-page nd)
  (let ((under (pages-under nd)))
    (if (node-list-empty? under)
        (next-page-beside nd)
        (node-list-first under))))

(define (next-page-beside nd)
  (if (top-element? nd)
      (empty-node-list)
      (let loop ((nl (follow nd)))
        (cond ((node-list-empty? nl) (next-page-beside (parent nd)))
              ((page? (node-list-first nl)) (node-list-first nl))
              (else (loop (node-list-rest nl)))))))

;; The page before a page: the last of all under the page before it
;; beside it, else what it is in.
(define (previous-page nd)
  (if (top-element? nd)
      (empty-node-list)
      (let loop ((nl (node-list-reverse (preced nd))))
        (cond ((node-list-empty? nl) (parent nd))
              ((page? (node-list-first nl)) (last-page-in (node-list-first nl)))
              (else (loop (node-list-rest nl)))))))

(define (last-page-in nd)
  (let ((under (pages-under nd)))
    (if (node-list-empty? under)
        nd
        (last-page-in (node-list-first (node-list-reverse under))))))

;; ------------------------------------------------------------------ texts

;; What is in a title and is not its text: where a title is said as a
;; string -- in the head of a page, in the data of the search -- these
;; are left out.
(define %html-unsaid%
  '("footnote" "indexterm" "remark" "anchor" "alt" "annotation" "footnoteref"))

;; The text of a node as a string: its characters and those of what it
;; holds, without what is in %html-unsaid%, every run of white space one
;; space.
(define (text-of nd)
  (squeezed (text-in nd)))

(define (text-in nd)
  (if (node-list-empty? (unsaid-in nd))
      (data nd)
      (let loop ((nl (children nd)) (out '()))
        (if (node-list-empty? nl)
            (apply string-append (reverse out))
            (let ((c (node-list-first nl)))
              (loop (node-list-rest nl)
                    (cond ((not (gi c)) (cons (data c) out))
                          ((member (gi c) %html-unsaid%) out)
                          (else (cons (text-in c) out)))))))))

(define (unsaid-in nd)
  (let loop ((names %html-unsaid%))
    (if (null? names)
        (empty-node-list)
        (let ((found (select-elements (descendants nd) (car names))))
          (if (node-list-empty? found) (loop (cdr names)) found)))))

;; The title of an element as a string, with its label before it
;; ("Chapter 3. Tides"); the word for the element where it has no title.
(define (title-text nd)
  (string-append (heading-prefix nd) (bare-title-text nd)))

(define (bare-title-text nd)
  (let* ((title (title-of nd))
         (text (cond ((not (node-list-empty? title)) (text-of title))
                     ((equal? (gi nd) "refentry") (refentry-name-text nd))
                     (else (element-word nd)))))
    ;; (a page has a title, whatever its element is: the element's name
    ;; where there is nothing else to say)
    (if (and (equal? text "") (page? nd))
        (gi nd)
        text)))

(define (refentry-name-text nd)
  (let* ((meta (first-child nd "refmeta"))
         (title (if (node-list-empty? meta) meta (first-child meta "refentrytitle")))
         (names (first-child nd "refnamediv"))
         (name (if (node-list-empty? names) names (first-child names "refname"))))
    (cond ((not (node-list-empty? title)) (text-of title))
          ((not (node-list-empty? name)) (text-of name))
          (else ""))))

;; A string as a script writes it, between quotation marks: a quotation
;; mark and a backslash with a backslash before them, a line end as a
;; space.
(define (script-string s)
  (let loop ((cs (string->list s)) (out (list #\")))
    (cond ((null? cs) (list->string (reverse (cons #\" out))))
          ((equal? (car cs) #\") (loop (cdr cs) (cons #\" (cons #\\ out))))
          ((equal? (car cs) #\\) (loop (cdr cs) (cons #\\ (cons #\\ out))))
          ((member (car cs) '(#\U-000A #\U-000D #\U-0009)) (loop (cdr cs) (cons #\space out)))
          (else (loop (cdr cs) (cons (car cs) out))))))

;; A list of strings with something between them.
(define (joined strings between)
  (let loop ((rest strings) (out ""))
    (cond ((null? rest) out)
          ((equal? out "") (loop (cdr rest) (car rest)))
          (else (loop (cdr rest) (string-append out between (car rest)))))))

;; A number of a document as a whole number above 0, or what is given.
(define (count-of s otherwise)
  (let ((n (number-of s #f)))
    (if (and n (integer? n) (> n 0)) n otherwise)))

;; The language a page says: the nearest xml:lang at or above its
;; element, else %default-language%.
(define (page-language nd)
  (let* ((own (inherited-attribute-string "xml:lang" nd))
         (said (if own own (inherited-attribute-string "lang" nd))))
    (if (and said (> (string-length said) 0))
        (language-tag said)
        %default-language%)))

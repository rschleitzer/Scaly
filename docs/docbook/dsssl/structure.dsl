;; structure.dsl -- what is asked of a document before anything is set:
;; which children of an element are its front, what a title page shows
;; and in which order, what has a line in the contents, whether an
;; element stands in a line of text, which column a cell of a table is
;; in, which picture of several is the one to show, the parts of a name
;; in their order.
;;
;; Nothing is set here; the pages and the HTML pages both ask this file.

;; ------------------------------------------------------------ the children

(define %division-front% '("title" "subtitle" "titleabbrev" "info"))

;; The children of a node whose names are among these, and those whose
;; names are not.
(define (children-in nd names)
  (let loop ((nl (children nd)) (out (empty-node-list)))
    (if (node-list-empty? nl)
        out
        (loop (node-list-rest nl)
              (if (member (gi (node-list-first nl)) names)
                  (node-list out (node-list-first nl))
                  out)))))

(define (children-except nd names)
  (let loop ((nl (children nd)) (out (empty-node-list)))
    (if (node-list-empty? nl)
        out
        (loop (node-list-rest nl)
              (if (and (gi (node-list-first nl))
                       (not (member (gi (node-list-first nl)) names)))
                  (node-list out (node-list-first nl))
                  out)))))

;; ------------------------------------------------------------ title pages

;; A title page shows the title, the subtitle and what the info holds: on
;; its front (recto) what the first list names, on its back (verso) what
;; the second names -- in HTML: at the head of the element's page, and
;; under it. A stylesheet over these defines a list again to say what a
;; title page shows.

(define (titlepage-wanted? nd)
  (case (gi nd)
    (("set") %generate-set-titlepage%)
    (("book") %generate-book-titlepage%)
    (("part") %generate-part-titlepage%)
    (("reference") %generate-reference-titlepage%)
    (("article") %generate-article-titlepage%)
    (else #f)))

(define (contents-wanted? nd)
  (case (gi nd)
    (("set") %generate-set-toc%)
    (("book") %generate-book-toc%)
    (("part") %generate-part-toc%)
    (("reference") %generate-reference-toc%)
    (("article") %generate-article-toc%)
    (else #f)))

;; Are the contents of this element on its title page?
(define (contents-on-titlepage? nd)
  (case (gi nd)
    (("part") %generate-part-toc-on-titlepage%)
    (("reference") %generate-reference-toc-on-titlepage%)
    (("article") %generate-article-toc-on-titlepage%)
    (else #f)))

(define (set-titlepage-recto-elements)
  '("title" "subtitle" "mediaobject" "org" "orgname" "authorgroup" "author" "editor"))

(define (set-titlepage-verso-elements)
  '("title" "subtitle" "org" "orgname" "authorgroup" "author" "editor"
    "edition" "pubdate" "copyright" "legalnotice" "revhistory"))

(define (book-titlepage-recto-elements)
  '("title" "subtitle" "mediaobject" "org" "orgname" "authorgroup" "author" "editor"))

(define (book-titlepage-verso-elements)
  '("title" "subtitle" "org" "orgname" "authorgroup" "author" "editor"
    "edition" "pubdate" "copyright" "abstract" "legalnotice" "revhistory"))

(define (part-titlepage-recto-elements)
  '("title" "subtitle"))

(define (part-titlepage-verso-elements)
  '())

(define (reference-titlepage-recto-elements)
  '("title" "subtitle" "org" "orgname" "authorgroup" "author" "editor"))

(define (reference-titlepage-verso-elements)
  '())

(define (article-titlepage-recto-elements)
  '("title" "subtitle" "org" "orgname" "authorgroup" "author" "releaseinfo"
    "copyright" "pubdate" "revhistory" "abstract"))

(define (article-titlepage-verso-elements)
  '())

;; What of an info is for programs and for a library's catalogue: on no
;; page.
(define %titlepage-never%
  '("titleabbrev" "keywordset" "subjectset" "itermset" "cover" "extendedlink"
    "meta" "biblioid"))

(define (recto-names owner)
  (case (gi owner)
    (("set") (set-titlepage-recto-elements))
    (("book") (book-titlepage-recto-elements))
    (("part") (part-titlepage-recto-elements))
    (("reference") (reference-titlepage-recto-elements))
    (("article") (article-titlepage-recto-elements))
    (else '("title" "subtitle"))))

(define (verso-names owner)
  (case (gi owner)
    (("set") (set-titlepage-verso-elements))
    (("book") (book-titlepage-verso-elements))
    (("part") (part-titlepage-verso-elements))
    (("reference") (reference-titlepage-verso-elements))
    (("article") (article-titlepage-verso-elements))
    (else '())))

;; What a title page can show of an element: its title and subtitle, and
;; the children of its info, in the order of the document.
(define (titlepage-candidates owner)
  (let loop ((nl (children owner)) (out (empty-node-list)))
    (if (node-list-empty? nl)
        out
        (loop (node-list-rest nl)
              (let* ((nd (node-list-first nl))
                     (g (gi nd)))
                (cond ((member g '("title" "subtitle")) (node-list out nd))
                      ((equal? g "info") (node-list out (element-children nd)))
                      (else out)))))))

;; Those of the nodes whose names are among `names`: in the order they
;; have, or -- where a title page is not set in the order of the document
;; -- in that of the names.
(define (chosen nodes names)
  (if %titlepage-in-info-order%
      (let loop ((nl nodes) (out (empty-node-list)))
        (cond ((node-list-empty? nl) out)
              ((member (gi (node-list-first nl)) names)
               (loop (node-list-rest nl) (node-list out (node-list-first nl))))
              (else (loop (node-list-rest nl) out))))
      (let by-name ((rest names) (out (empty-node-list)))
        (if (null? rest)
            out
            (by-name (cdr rest)
                     (node-list out (select-elements nodes (car rest))))))))

;; Those whose names are not among `names`.
(define (not-chosen nodes names)
  (let loop ((nl nodes) (out (empty-node-list)))
    (cond ((node-list-empty? nl) out)
          ((member (gi (node-list-first nl)) names) (loop (node-list-rest nl) out))
          (else (loop (node-list-rest nl) (node-list out (node-list-first nl)))))))

;; The element a title or a child of an info is said of.
(define (titlepage-owner nd)
  (let ((up (parent nd)))
    (if (equal? (gi up) "info") (parent up) up)))

;; Is this element set on the front of a title page?
(define (on-recto? nd)
  (let ((owner (titlepage-owner nd)))
    (and (named? owner '("set" "book" "part" "reference" "article"))
         (member (gi nd) (recto-names owner))
         #t)))

;; ---------------------------------------------------------------- contents

;; Has this node a line in the contents? A division or a component has; a
;; section has down to the depth wanted, counted from its component.
(define (contents-line? nd)
  (let ((g (gi nd)))
    (cond ((not g) #f)
          ((member g '("book" "part" "reference")) #t)
          ((equal? g "toc") #f)
          ((member g %components%) #t)
          ((member g '("section" "sect1" "sect2" "sect3" "sect4" "sect5" "simplesect" "refsection" "refsect1"))
           (<= (section-level nd) %toc-section-depth%))
          (else #f))))

;; ------------------------------------------------------------------ lines

;; Elements that hold elements and are set as ONE line of them: what
;; stands in them stands in a line.
(define %line-makers%
  '("author" "editor" "othercredit" "collab" "copyright" "production"
    "cmdsynopsis" "funcprototype" "funcdef" "paramdef" "fieldsynopsis"
    "methodsynopsis" "constructorsynopsis" "destructorsynopsis"
    "typedefsynopsis" "macroprototype" "macrodef" "enumitem" "methodparam"
    "ooclass" "ooexception" "oointerface" "biblioentry" "biblioset"
    "refnamediv" "keycombo" "menuchoice" "arg" "group" "citerefentry"
    "affiliation" "publisher" "confgroup" "person" "org" "synopfragment"))

;; Elements that hold text and may hold blocks as well.
(define %block-holders% '("para" "entry" "td" "th" "caption"))

;; Is this element set in a line of text -- because what it stands in is?
(define (set-in-line? nd)
  (let ((up (parent nd)))
    (cond ((or (node-list-empty? up) (not (gi up))) #f)
          ((member (gi up) %line-makers%) #t)
          ((member (gi up) '("footnote" "annotation")) #f)
          ((member (gi up) %text-elements%)
           (if (member (gi up) %block-holders%)
               (if (member (gi nd) %inline-elements%) #t #f)
               #t))
          (else (set-in-line? up)))))

;; Does this element hold nothing that is set as a block?
(define (text-only? nd)
  (let loop ((nl (children nd)))
    (cond ((node-list-empty? nl) #t)
          ((and (gi (node-list-first nl))
                (not (member (gi (node-list-first nl)) %inline-elements%)))
           #f)
          (else (loop (node-list-rest nl))))))

;; ------------------------------------------------------------------ tables

(define (html-table? nd)
  (node-list-empty? (child-elements nd "tgroup")))

;; The frame of a table: what it says, what its table says, else the
;; default.
(define (frame-of tgroup)
  (let ((said (attr "frame" (parent tgroup))))
    (if said said %table-frame-default%)))

;; How many columns a group has: what it says, else as many as its first
;; row has cells.
(define (columns-of tgroup)
  (let ((said (number-of (attr "cols" tgroup) #f)))
    (if (and said (integer? said) (> said 0))
        said
        (let ((row (node-list-first (select-elements (descendants tgroup) "row"))))
          (if (node-list-empty? row)
              1
              (let ((n (node-list-length (element-children row))))
                (if (> n 0) n 1)))))))

;; The colspec of a column by its number, where the group has one: a
;; colspec says its number, or is one after the colspec before it.
(define (colspec-number spec)
  (let ((said (number-of (attr "colnum" spec) #f)))
    (if said
        said
        (let ((before (previous-colspec spec)))
          (if (node-list-empty? before) 1 (+ 1 (colspec-number before)))))))

(define (previous-colspec spec)
  (let loop ((nl (node-list-reverse (preced spec))))
    (cond ((node-list-empty? nl) (empty-node-list))
          ((equal? (gi (node-list-first nl)) "colspec") (node-list-first nl))
          (else (loop (node-list-rest nl))))))

(define (colspec-named tgroup name)
  (let loop ((nl (child-elements tgroup "colspec")))
    (cond ((node-list-empty? nl) (empty-node-list))
          ((equal? (attr "colname" (node-list-first nl)) name) (node-list-first nl))
          (else (loop (node-list-rest nl))))))

(define (colspec-numbered tgroup k)
  (let loop ((nl (child-elements tgroup "colspec")))
    (cond ((node-list-empty? nl) (empty-node-list))
          ((= (colspec-number (node-list-first nl)) k) (node-list-first nl))
          (else (loop (node-list-rest nl))))))

;; The group of a cell, of a row.
(define (tgroup-of nd)
  (ancestor-named nd '("tgroup" "entrytbl")))

;; The column a cell begins in where it names one; #f where it is simply
;; the next.
(define (cell-column entry)
  (let* ((group (tgroup-of entry))
         (name (let ((from (attr "namest" entry)))
                 (if from from (attr "colname" entry))))
         (spec (if (and name (not (node-list-empty? group)))
                   (colspec-named group name)
                   (empty-node-list))))
    (if (node-list-empty? spec) #f (colspec-number spec))))

;; How many columns a cell spans: from namest to nameend.
(define (cell-span entry)
  (let* ((group (tgroup-of entry))
         (from (attr "namest" entry))
         (to (attr "nameend" entry)))
    (if (and from to (not (node-list-empty? group)))
        (let ((a (colspec-named group from))
              (b (colspec-named group to)))
          (if (or (node-list-empty? a) (node-list-empty? b))
              1
              (let ((n (+ 1 (- (colspec-number b) (colspec-number a)))))
                (if (> n 0) n 1))))
        1)))

;; What a cell, its row, its group or its table says in an attribute; #f
;; where none says anything.
(define (cell-says name entry)
  (let loop ((nd entry))
    (cond ((node-list-empty? nd) #f)
          ((not (gi nd)) #f)
          ((attr name nd) (attr name nd))
          ((member (gi nd) '("table" "informaltable")) #f)
          (else (loop (parent nd))))))

;; ------------------------------------------------------------------ names

;; The characters of a name a line may end behind, and those it may end
;; before (%name-wrap%, %name-wrap-after%, %name-wrap-before%): "" where
;; a name is a word like another.
(define (name-after)
  (if (and %name-wrap% (string? %name-wrap-after%)) %name-wrap-after% ""))

(define (name-before)
  (if (and %name-wrap% (string? %name-wrap-before%)) %name-wrap-before% ""))

;; The elements that are ONE thing to a reader with the blanks in them,
;; and stay in one line (%name-keep-blanks%): an option with its
;; argument, a command with what it is given.
(define %bound-names% '("option" "command"))

(define (name-bound? #!optional (nd (current-node)))
  (if (and %name-keep-blanks% (member (gi nd) %bound-names%)) #t #f))

;; ---------------------------------------------------------------- pictures

;; The file an imagedata names, with the default extension where its name
;; has none; #f where it names no file.
(define (picture-file data)
  (let ((file (attr-text "fileref" data)))
    (cond ((not file) #f)
          ((and %graphic-default-extension%
                (not (member (extension-of file) %graphic-extensions%)))
           (string-append file "." %graphic-default-extension%))
          (else file))))

(define (extension-of file)
  (let loop ((i (- (string-length file) 1)))
    (cond ((< i 0) "")
          ((equal? (string-ref file i) #\.) (substring file (+ i 1) (string-length file)))
          (else (loop (- i 1))))))

;; The imagedata to show of a mediaobject: the first the engine can show,
;; else the first that names a file; an empty list where none does.
(define (picture-of media)
  (let ((all (select-elements (descendants media) "imagedata")))
    (let loop ((nl all) (any (empty-node-list)))
      (cond ((node-list-empty? nl) any)
            ((showable? (node-list-first nl)) (node-list-first nl))
            (else (loop (node-list-rest nl)
                        (if (and (node-list-empty? any) (picture-file (node-list-first nl)))
                            (node-list-first nl)
                            any)))))))

;; The object an imagedata is the data of.
(define (object-of data)
  (ancestor-named data '("imageobject")))

;; ------------------------------------------------------------------- names

(define %name-parts%
  '("honorific" "firstname" "givenname" "othername" "surname" "lineage"))

;; Has this element text of its own that is more than white space?
(define (own-text? nd)
  (let loop ((nl (children nd)))
    (cond ((node-list-empty? nl) #f)
          ((and (not (gi (node-list-first nl)))
                (not (blank-string? (data (node-list-first nl)))))
           #t)
          (else (loop (node-list-rest nl))))))

(define (name-in-order nd)
  (let* ((first (children-in nd '("firstname" "givenname")))
         (other (children-in nd '("othername")))
         (order (node-list
                  (children-in nd '("honorific"))
                  first
                  (if %author-othername-in-middle% other (empty-node-list))
                  (children-in nd '("surname"))
                  (if %author-othername-in-middle% (empty-node-list) other)
                  (children-in nd '("lineage"))
                  (children-except nd %name-parts%))))
    (let loop ((nl order) (first? #t) (out (empty-sosofo)))
      (if (node-list-empty? nl)
          out
          (loop (node-list-rest nl)
                #f
                (sosofo-append out
                  (if first? (empty-sosofo) (literal " "))
                  (process-node-list (node-list-first nl))))))))

;; ---------------------------------------------------------------- synopses

;; The element children of the current node, one after the other, with
;; this between them.
(define (spaced-children between)
  (let loop ((nl (element-children (current-node))) (first? #t) (out (empty-sosofo)))
    (if (node-list-empty? nl)
        out
        (loop (node-list-rest nl)
              #f
              (sosofo-append out
                (if first? (empty-sosofo) (literal between))
                (process-node-list (node-list-first nl)))))))

;; What stands around an argument or a group by its choice, and behind it
;; where it may be repeated.
(define (choice-open nd)
  (let ((choice (attr "choice" nd)))
    (cond ((equal? choice "req") "{")
          ((equal? choice "plain") "")
          (else "["))))

(define (choice-close nd)
  (let ((choice (attr "choice" nd)))
    (string-append
      (cond ((equal? choice "req") "}")
            ((equal? choice "plain") "")
            (else "]"))
      (if (equal? (attr "rep" nd) "repeat") "..." ""))))

;; "int main(int argc, char **argv);" (%funcsynopsis-style% 'ansi) -- or
;; the names alone between the parentheses and the declarations under the
;; line, each moved in ('kr):
;;
;;   int main(argc, argv)
;;     int argc;
;;     char **argv;
;;
;; There the line is the paragraph of funcdef and each declaration that of
;; its paramdef: a prototype that holds paragraphs makes none itself.
(define (kr?) (equal? %funcsynopsis-style% 'kr))

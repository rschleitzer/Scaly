;; references.dsl -- what a reference says: the text of an xref, of a
;; link without text, of a reference to a reference page.
;;
;; Nothing here says how it is set. The text is made of the element
;; referred to -- its label, its title shown again, the word for it --,
;; and whoever sets it (links.dsl for pages, html-links.dsl for HTML) puts
;; the link around it. Two things differ between the two and are asked of
;; them: the page an element stands on (reference-page: #f where there
;; are no pages) and a text set in italics (reference-posture).

;; What an xref says, without the link: where it is shown again -- in a
;; title in the contents -- it is text.
(define (xref-text)
  (reference-said (target-of (attr "linkend"))))

;; ... to an element given: an xref's linkend, the target of an olink.
(define (reference-said to)
  (let ((end (target-of (attr "endterm"))))
    (cond ((node-list-empty? to) (literal (gentext "xref-missing")))
          ((attr-text "xreflabel" to) (in-other-book to (literal (attr-text "xreflabel" to))))
          ((not (node-list-empty? end))
           (in-other-book to (with-mode again (process-node-list (children end)))))
          ((styled-reference to (attr-text "xrefstyle"))
           (in-other-book to (styled-reference to (attr-text "xrefstyle"))))
          (else (reference-to to)))))

;; ------------------------------------------- a reference into another book

;; The book of a set an element is in, itself where it is one; an empty
;; list in a document that is no set, and for what stands in no book.
(define (book-around nd)
  (if (equal? (gi (document-element nd)) "set")
      (if (equal? (gi nd) "book") nd (ancestor-named nd '("book")))
      (empty-node-list)))

;; Does a reference from where the current node stands to this element
;; lead into ANOTHER book of the set?
(define (other-book? to)
  (let ((there (book-around to))
        (here (book-around (current-node))))
    (and (not (node-list-empty? there))
         (not (node-list-empty? here))
         (not (node-list=? there here)))))

;; What a reference to an element says, the book said where it is
;; another: a number alone would be looked for in the book it is read
;; in, where every book of a set has its Chapter 1 -- so behind the
;; number stands the title ("Chapter 2, "Tides""), and behind both the
;; book.
(define (reference-to to)
  (in-other-book to
    (if (and %xref-other-book%
             (other-book? to)
             (label-of to)
             (not (member (gi to) '("biblioentry" "bibliomixed" "refentry")))
             (not (node-list-empty? (title-of to))))
        (sosofo-append (reference-text to) (literal ", ") (titled-reference to))
        (reference-text to))))

;; What is said of an element, and behind it the book where the element
;; is in another book of the set than the reference: as the words of
;; the language have it ("xref-other-book": %r what is said, %b the
;; title of the book, set as a title that is cited). A reference to the
;; other book itself is what it is.
(define (in-other-book to said)
  (if (and %xref-other-book% (other-book? to) (not (equal? (gi to) "book")))
      (let* ((template (gentext "xref-other-book" to))
             (book (reference-posture #t (title-again (book-around to))))
             (n (string-length template)))
        (let loop ((i 0) (from 0) (out (empty-sosofo)))
          (cond ((>= (+ i 1) n)
                 (sosofo-append out (literal (substring template from n))))
                ((and (equal? (string-ref template i) #\%)
                      (member (string-ref template (+ i 1)) '(#\r #\b)))
                 (loop (+ i 2) (+ i 2)
                       (sosofo-append out
                         (literal (substring template from i))
                         (if (equal? (string-ref template (+ i 1)) #\r) said book))))
                (else (loop (+ i 1) from out)))))
      said))

;; What a reference says where it says how (xrefstyle), as the
;; stylesheets for XSL read it:
;;
;;   select: label title page       pieces, a comma between them -- label
;;                                  ("Chapter 3"), labelname ("Chapter"),
;;                                  labelnumber ("3"), title, quotedtitle,
;;                                  page, pageabbrev, Page, nopage
;;   template: see %n, %t (p. %p)   a text with %n the number, %t the
;;                                  title, %p the page
;;
;; #f for a style that is neither: the reference is set as any other.
(define (styled-reference to how)
  (cond ((not how) #f)
        ((starts-with? how "select:")
         (let loop ((words (split-names (substring how 7 (string-length how))))
                    (first? #t)
                    (out (empty-sosofo)))
           (if (null? words)
               out
               (let ((piece (reference-piece to (car words))))
                 (if piece
                     (loop (cdr words) #f
                           (sosofo-append out (literal (if first? "" ", ")) piece))
                     (loop (cdr words) first? out))))))
        ((starts-with? how "template:")
         (reference-template to (string-trim (substring how 9 (string-length how)))))
        (else #f)))

;; One piece of a reference by its word; #f where the element has no such
;; thing, or the word asks for nothing.
(define (reference-piece to word)
  (let ((label (label-of to))
        (title? (not (node-list-empty? (title-of to)))))
    (cond ((equal? word "label")
           (if label
               (let ((template (gentext (string-append "xref-" (reference-kind (gi to))) to)))
                 (literal (if (> (string-length template) 0) (fill-in template "%n" label) label)))
               #f))
          ((equal? word "labelname")
           (if (> (string-length (element-word to)) 0) (literal (element-word to)) #f))
          ((equal? word "labelnumber") (if label (literal label) #f))
          ((equal? word "title") (if title? (title-again to) #f))
          ((equal? word "quotedtitle") (if title? (titled-reference to) #f))
          ((member word '("page" "Page"))
           (reference-page to (if (equal? word "Page") "xref-Page" "xref-page")))
          ((equal? word "pageabbrev")
           (reference-page to "xref-pageabbrev"))
          (else #f))))

;; A template with its places filled: %n, %t, %p.
(define (reference-template to template)
  (let loop ((i 0) (from 0) (out (empty-sosofo)))
    (cond ((>= (+ i 1) (string-length template))
           (sosofo-append out (literal (substring template from (string-length template)))))
          ((and (equal? (string-ref template i) #\%)
                (member (string-ref template (+ i 1)) '(#\n #\t #\p)))
           (loop (+ i 2) (+ i 2)
                 (sosofo-append out
                   (literal (substring template from i))
                   (case (string-ref template (+ i 1))
                     ((#\n) (literal (let ((label (label-of to))) (if label label ""))))
                     ((#\t) (title-again to))
                     (else (let ((page (reference-page to #f)))
                             (if page page (empty-sosofo))))))))
          (else (loop (+ i 1) from out)))))

;; The element another element leads to by an attribute of its own:
;; whatever names a linkend, to that; a nonterminal, to the production
;; that defines it (def: the ID of the production, as it is or behind a
;; number sign). An empty list where it leads nowhere.
(define (referred #!optional (nd (current-node)))
  (let ((to (target-of (attr "linkend" nd))))
    (if (and (node-list-empty? to) (equal? (gi nd) "nonterminal"))
        (let ((def (attr-text "def" nd)))
          (target-of (if (and def (starts-with? def "#"))
                         (substring def 1 (string-length def))
                         def)))
        to)))

;; The element an olink leads to, where it is one of THIS document: a
;; set of books is one document, and a book of it is named by its ID
;; (targetdoc), a place by its own (targetptr). With targetdoc the
;; place is looked for in that book alone; a targetdoc that is no ID of
;; this document names another document, and nothing here. An empty
;; list for what is not found: there is no database of other documents.
(define (olink-target #!optional (nd (current-node)))
  (let* ((doc (attr-text "targetdoc" nd))
         (ptr (attr-text "targetptr" nd))
         (home (target-of doc))
         (to (target-of ptr)))
    (cond ((and doc (node-list-empty? home)) (empty-node-list))
          ((not ptr) home)
          ((node-list-empty? to) to)
          ((not doc) to)
          ((node-list=? to home) to)
          (else
           (let loop ((p (parent to)))
             (cond ((node-list-empty? p) (empty-node-list))
                   ((node-list=? p home) to)
                   (else (loop (parent p)))))))))

;; What an olink without text and without a target here says: the
;; document and the place it names.
(define (olink-said #!optional (nd (current-node)))
  (let ((doc (attr-text "targetdoc" nd))
        (ptr (attr-text "targetptr" nd))
        (href (attr-text "xlink:href" nd)))
    (cond ((and doc ptr) (string-append doc ": " ptr))
          (doc doc)
          (ptr ptr)
          (href href)
          (else (gentext "xref-missing")))))

;; The same where a text is shown AGAIN (a title in the contents, the text
;; of a term in a reference): the label alone, or the word for the
;; element, never the element's text again -- a reference in a text to
;; that text itself would be set without end.
(define (xref-text-short)
  (let ((to (target-of (attr "linkend"))))
    (cond ((node-list-empty? to) (literal (gentext "xref-missing")))
          ((attr-text "xreflabel" to) (literal (attr-text "xreflabel" to)))
          (else
           (let* ((g (gi to))
                  (label (label-of to))
                  (template (gentext (string-append "xref-" (reference-kind g)) to)))
             (cond ((and label (> (string-length template) 0))
                    (literal (fill-in template "%n" label)))
                   (label (literal label))
                   ((> (string-length (element-word to)) 0) (literal (element-word to)))
                   (else (literal (gentext "xref-missing")))))))))

(define (reference-kind g)
  (if (member g '("section" "sect1" "sect2" "sect3" "sect4" "sect5" "simplesect" "refsection" "refsect1" "refsect2" "refsect3"))
      "section"
      g))

;; What a reference to an entry of a bibliography says: its title
;; (biblio-xref-title), else its abbreviation, else its number where the
;; entries have numbers; #f where it has none of them -- then its ID is
;; said, in brackets.
(define (entry-reference to)
  (let ((title (first-child to "title"))
        (abbrev (first-child to "abbrev")))
    (cond ((and biblio-xref-title (not (node-list-empty? title)))
           (reference-posture #t
             (with-mode again (process-node-list (children title)))))
          ((not (node-list-empty? abbrev))
           (sosofo-append
             (literal "[")
             (with-mode again (process-node-list (children abbrev)))
             (literal "]")))
          (biblio-number
           (literal "[" (number->string (entry-number to)) "]"))
          (else #f))))

;; What a reference to an element says: "Chapter 3", "Section 2.1",
;; "Figure 4.2" for what has a number; the title in quotation marks for
;; what has a title and no number; the element's own text for a term; and
;; the word for the element for anything else.
(define (reference-text to)
  (let* ((g (gi to))
         (label (label-of to))
         (kind (reference-kind g))
         (template (gentext (string-append "xref-" kind) to)))
    (cond ((and label (> (string-length template) 0))
           (literal (fill-in template "%n" label)))
          (label (literal label))
          ((equal? g "refentry") (refentry-reference to))
          ((and (member g '("biblioentry" "bibliomixed")) (entry-reference to)) (entry-reference to))
          ((not (node-list-empty? (title-of to)))
           (titled-reference to))
          ((member g '("term" "glossterm" "firstterm" "biblioentry" "bibliomixed" "phrase" "anchor" "seg" "member"))
           (if (member g '("anchor" "biblioentry" "bibliomixed"))
               (literal "[" (let ((id (attr-text "xml:id" to))) (if id id (gentext "xref-missing"))) "]")
               (with-mode again (process-node-list (children to)))))
          ((member g '("varlistentry" "glossentry"))
           (with-mode again
             (process-node-list
               (children (let ((term (first-child to (if (equal? g "varlistentry") "term" "glossterm"))))
                           (if (node-list-empty? term) to term))))))
          ((equal? g "footnote") (literal (footnote-number to)))
          ((equal? g "co") (literal "(" (number->string (element-number to)) ")"))
          ((> (string-length (element-word to)) 0) (literal (element-word to)))
          (else (literal (gentext "xref-missing"))))))

(define (titled-reference to)
  (let* ((template (gentext "xref-title" to))
         (at (let loop ((i 0))
               (cond ((> (+ i 2) (string-length template)) #f)
                     ((equal? (substring template i (+ i 2)) "%t") i)
                     (else (loop (+ i 1)))))))
    (if at
        (sosofo-append
          (literal (substring template 0 at))
          (title-again to)
          (literal (substring template (+ at 2) (string-length template))))
        (title-again to))))

;; ------------------------------------------------------ reference pages

;; What a reference page is called, shown again: in its heading, in the
;; contents, at the head of its pages.
(define (refentry-name-again nd)
  (let* ((meta (first-child nd "refmeta"))
         (title (if (node-list-empty? meta) meta (first-child meta "refentrytitle")))
         (names (first-child nd "refnamediv"))
         (name (if (node-list-empty? names) names (first-child names "refname"))))
    (cond ((not (node-list-empty? title))
           (with-mode again (process-node-list (children title))))
          ((not (node-list-empty? name))
           (with-mode again (process-node-list (children name))))
          (else (empty-sosofo)))))

;; What a reference to a reference page says: its title, or its first
;; name, and the section of the manual behind it.
(define (refentry-reference to)
  (let* ((meta (first-child to "refmeta"))
         (title (if (node-list-empty? meta) meta (first-child meta "refentrytitle")))
         (volume (if (node-list-empty? meta) meta (first-child meta "manvolnum")))
         (names (first-child to "refnamediv"))
         (name (if (node-list-empty? names) names (first-child names "refname"))))
    (reference-posture %refentry-xref-italic%
      (sosofo-append
        (with-mode again
          (process-node-list (children (if (node-list-empty? title) name title))))
        (if (and %refentry-xref-manvolnum% (not (node-list-empty? volume)))
            (sosofo-append
              (literal "(")
              (with-mode again (process-node-list (children volume)))
              (literal ")"))
            (empty-sosofo))))))

;; html-blocks.dsl -- paragraphs and what stands between them in HTML:
;; admonitions, figures and examples with their titles, quotations,
;; sidebars, lists of every kind, procedures, questions and answers,
;; glossaries; what is in a document for whoever writes it.

;; -------------------------------------------------------------- paragraphs

(element para (paragraph))
(element simpara (paragraph))

;; A paragraph is a p. One that holds a list, a table or a listing -- a
;; paragraph of DocBook may -- is a div of the same class: a p of HTML
;; ends where a block begins.
(define (paragraph)
  (let* ((nd (current-node))
         (up (parent nd))
         (title (if (equal? (gi up) "formalpara") (title-of up) (empty-node-list)))
         (lead (if (or (node-list-empty? title) (empty-element? title))
                   (empty-sosofo)
                   (with-mode run-in (process-node-list title)))))
    (if (text-only? nd)
        (elb "p" lead (process-children))
        (elb "div" lead (process-children)))))

;; A paragraph with a title that runs into its first line.
(element formalpara (elb "div" (line-end) (process-children)))

;; The title where it is run in: closed with a full stop unless it
;; closes itself.
(mode run-in
  (element title
    (let* ((text (string-trim (data (current-node))))
           (last (if (> (string-length text) 0)
                     (string-ref text (- (string-length text) 1))
                     #\.)))
      (sosofo-append
        (el "strong"
          (process-children)
          (literal (if (member last %content-title-end-punct%)
                       ""
                       %default-title-end-punct%)))
        (literal " ")))))

;; ------------------------------------------------------------- admonitions

(element note (admonition))
(element tip (admonition))
(element important (admonition))
(element caution (admonition))
(element warning (admonition))
(element danger (admonition))

;; An admonition is an aside: under its title, or under the word for it
;; where the document gives it none.
(define (admonition)
  (let ((nd (current-node)))
    (elb-with "aside" (list (list "role" (if (peril? nd) "alert" "note")))
      (line-end)
      (if %admon-graphics%
          (void "img" (list (list "class" "admon-graphic")
                            (list "src" (media-address ($admon-graphic$ nd)))
                            (list "alt" "")))
          (empty-sosofo))
      (if (node-list-empty? (title-of nd))
          (hb "p" '(("class" "title")) (literal (element-word nd)))
          (empty-sosofo))
      (process-children))))

;; ---------------------------------------------------------- formal objects

(element figure (formal))
(element example (formal))
(element informalfigure (elb "figure" (line-end) (process-children)))
(element informalexample (elb "div" (line-end) (process-children)))
(element screenshot (elb "figure" (line-end) (process-children)))
(element task (elb "div" (line-end) (process-children)))
(element formalgroup (elb "div" (line-end) (process-children)))
(element result (elb "div" (line-end) (process-children)))

;; A figure or an example: its title over it or under it, by its own rule
;; either way (%figure-title-after%, %example-title-after%).
(define (formal)
  (let* ((nd (current-node))
         (heads (children-in nd '("title" "titleabbrev" "info")))
         (body (children-except nd '("title" "titleabbrev" "info"))))
    (elb-classed "figure" (if (title-after? nd) "title-after" #f)
      (line-end)
      (if (title-after? nd)
          (sosofo-append (process-node-list body) (process-node-list heads))
          (process-children)))))

;; ----------------------------------------------------- quotations, sidebars

(element blockquote (quotation))
(element epigraph (quotation))

(define (quotation)
  (let ((nd (current-node)))
    (elb "blockquote"
      (line-end)
      (process-node-list (children-except nd '("attribution")))
      (process-node-list (children-in nd '("attribution"))))))

(element attribution
  (if (set-in-line? (current-node))
      (el "span" (process-children))
      (elb "p" (literal "\U-2014; ") (process-children))))

(element sidebar (elb "aside" (line-end) (process-children)))

;; ------------------------------------------- for whoever writes a document

;; An editor's remark (%show-comments%).
(element remark
  (if %show-comments%
      (if (set-in-line? (current-node))
          (el "span" (process-children))
          (elb "p" (process-children)))
      (place-only)))

;; A note on something else in the document (%show-annotations%).
(element annotation
  (if %show-annotations%
      (elb "aside" (line-end) (process-children))
      (place-only)))

;; An index term is a place the index leads to, and nothing else on a
;; page. Shown (%show-indexterms%) it stands where it is in the text,
;; small, in a colour of its own, between single angle marks, as on the
;; printed page: what it is filed under, three dots where it begins or
;; ends a range, the elements it names behind an at sign.
(element indexterm
  (let* ((nd (current-node))
         (class (attr "class" nd))
         (zone (attr-text "zone" nd))
         (start (target-of (attr "startref" nd)))
         (shown (if %show-indexterms%
                    (sosofo-append
                      (literal "\U-2039;")
                      (if (equal? class "endofrange")
                          (sosofo-append
                            (literal "\U-2026;")
                            (if (node-list-empty? start)
                                (empty-sosofo)
                                (sosofo-append
                                  (literal " ")
                                  (with-mode again
                                    (process-node-list (children (first-child start "primary")))))))
                          (empty-sosofo))
                      (process-children)
                      (if (equal? class "startofrange") (literal " \U-2026;") (empty-sosofo))
                      (if zone (literal " @ " zone) (empty-sosofo))
                      (literal "\U-203A;"))
                    (empty-sosofo))))
    (cond ((or (not %show-indexterms%) (set-in-line? nd))
           (h "span" (own-attributes nd (if %show-indexterms% "shown" #f)) shown))
          (else (elb-classed "p" "shown" shown)))))

(define (indexterm-part before)
  (el "span"
    (if (node-list-empty? (previous-element (current-node)))
        (empty-sosofo)
        (literal before))
    (process-children)))

(define (indexterm-reference word)
  (el "span"
    (if (node-list-empty? (previous-element (current-node)))
        (empty-sosofo)
        (literal "; "))
    (h "i" '() (literal (gentext word) " "))
    (process-children)))

(element primary (indexterm-part ""))
(element secondary (indexterm-part ", "))
(element tertiary (indexterm-part ", "))
(element see (indexterm-reference "index-see"))
(element seealso (indexterm-reference "index-seealso"))

;; A place a link can lead to, and nothing else.
(element anchor
  (h "span" (list (list "id" (attr-text "xml:id")) (list "class" "anchor"))))

;; ------------------------------------------------------- lists with marks

;; What stands in a list before its items -- a title, paragraphs -- and
;; the items: the first stand over the list of HTML, the items in it.
(define (list-of name items atts)
  (let ((nd (current-node)))
    (elb "div"
      (line-end)
      (process-node-list (children-except nd items))
      (hb name atts
        (line-end)
        (process-node-list (children-in nd items))))))

;; How a list of HTML is told the mark its items have, where the document
;; says one; #f where it says none and the style sheet decides.
(define (mark-style said)
  (cond ((not said) #f)
        ((member said '("bullet" "disc")) "list-style-type: disc")
        ((member said '("dash" "endash")) "list-style-type: '\U-2013;  '")
        ((member said '("box" "square")) "list-style-type: square")
        ((member said '("circle" "opencircle")) "list-style-type: circle")
        ((equal? said "none") "list-style-type: none")
        (else #f)))

(define (compact-class nd)
  (if (equal? (attr "spacing" nd) "compact") "compact" #f))

(element itemizedlist
  (list-of "ul" '("listitem")
    (list (list "class" (compact-class (current-node)))
          (list "style" (mark-style (attr-text "mark"))))))

;; A counted list: how it counts and where it begins are the list's of
;; HTML to say (type, start) -- one that counts with the numbers of the
;; list above it (inheritnum) has its numbers written out.
(element orderedlist
  (let* ((nd (current-node))
         (inherit? (equal? (attr "inheritnum" nd) "inherit"))
         (start (list-start nd)))
    (list-of "ol" '("listitem")
      (list (list "class" (cond ((and inherit? (compact-class nd)) "inheritnum compact")
                                (inherit? "inheritnum")
                                (else (compact-class nd))))
            (list "type" (if inherit? #f (list-format nd)))
            (list "start" (if (or inherit? (= start 1)) #f (number->string start)))))))

(element listitem
  (let* ((nd (current-node))
         (in (parent nd))
         (g (gi in)))
    (cond ((equal? g "varlistentry")
           (elb "dd" (process-children)))
          ((and (equal? g "orderedlist") (equal? (attr "inheritnum" in) "inherit"))
           (elb "li"
             (h "span" '(("class" "label")) (literal (item-label nd) ". "))
             (h "div" '(("class" "item")) (process-children))))
          (else
           (elb-with "li" (list (list "style" (mark-style (attr-text "override"))))
             (process-children))))))

;; ------------------------------------------------------------------ terms

;; A list of terms is a dl: each term a dt, what it means the dd.
(define (terms-as-table? nd)
  (or %always-format-variablelist-as-table%
      (and %may-format-variablelist-as-table% (attr-text "termlength" nd) #t)))

(element variablelist
  (list-of "dl" '("varlistentry")
    (list (list "class" (if (terms-as-table? (current-node)) "beside" #f)))))

(element varlistentry (elb "div" (line-end) (process-children)))
(element term (elb "dt" (process-children)))

;; ------------------------------------------------------------ plain lists

;; A list of short things: in the line (inline), else in columns -- down
;; the columns, or across them (horiz).
(element simplelist
  (let* ((nd (current-node))
         (type (attr "type"))
         (columns (count-of (attr "columns") 1)))
    (cond ((or (equal? type "inline") (set-in-line? nd))
           (el "span" (process-children)))
          ((equal? type "horiz")
           (elb-with "ul" (list (list "style" (string-append "grid-template-columns: repeat("
                                                             (number->string columns) ", 1fr)")))
             (line-end)
             (process-children)))
          (else
           (elb-with "ul" (list (list "style" (if (> columns 1)
                                                  (string-append "column-count: " (number->string columns))
                                                  #f)))
             (line-end)
             (process-children))))))

(element member
  (let* ((in (parent (current-node)))
         (type (attr "type" in)))
    (if (or (equal? type "inline") (set-in-line? in))
        (el "span"
          (process-children)
          (literal (if (node-list-empty? (next-element (current-node))) "" ", ")))
        (elb "li" (process-children)))))

;; A list in segments: each segment a line, the title of its column
;; before it.
(element segmentedlist (elb "div" (line-end) (process-children)))
(element segtitle (empty-sosofo))
(element seglistitem (elb "div" (line-end) (process-children)))

(element seg
  (let* ((nd (current-node))
         (titles (child-elements (parent (parent nd)) "segtitle"))
         (k (- (child-number nd) 1)))
    (elb "p"
      (if (< k (node-list-length titles))
          (h "strong" '(("class" "segtitle"))
            (with-mode again (process-node-list (node-list-ref titles k)))
            (literal ": "))
          (empty-sosofo))
      (process-children))))

(mode again
  (element segtitle (process-children)))

;; ------------------------------------------------------------- procedures

;; A procedure: its steps are an ol, counted 1, a, i by how deep they
;; are, and what stands before them stands before it.
(define (step-type nd)
  (case (modulo (depth-in nd '("substeps" "stepalternatives")) 5)
    ((0) "1") ((1) "a") ((2) "i") ((3) "A") (else "I")))

(define (steps-of nd)
  (hb "ol" (list (list "class" "steps") (list "type" (step-type (node-list-first (children-in nd '("step"))))))
    (line-end)
    (process-node-list (children-in nd '("step")))))

(element procedure
  (let ((nd (current-node)))
    (elb "div"
      (line-end)
      (process-node-list (children-except nd '("step" "result")))
      (steps-of nd)
      (process-node-list (children-in nd '("result"))))))

(element substeps (elb "div" (line-end) (steps-of (current-node))))

(element stepalternatives
  (elb "ul" (line-end) (process-children)))

(element step (elb "li" (process-children)))

;; --------------------------------------------------- questions and answers

(element qandaset (elb "div" (line-end) (process-children)))
(element qandaentry (elb "div" (line-end) (process-children)))

;; A question or an answer: what the set says stands before it -- "Q:",
;; the number of the question, the label it gives itself -- and its
;; blocks beside that.
(define (asked)
  (let* ((nd (current-node))
         (own (first-child nd "label"))
         (said (qanda-label nd)))
    (elb "div"
      (if (node-list-empty? own)
          (if (equal? said "")
              (empty-sosofo)
              (h "span" '(("class" "label")) (literal said)))
          (process-node-list own))
      (h "div" '(("class" "item"))
        (process-node-list (children-except nd '("label")))))))

(element question (asked))
(element answer (asked))
(element label (el "span" (process-children)))

;; ---------------------------------------------------------------- glossary

;; The entries of a glossary are a dl: of each the term a dt, what it
;; means and what it refers to a dd. What stands before the entries
;; stands before the list.
(define %glossary-entries% '("glossentry"))

(define (glossary-list nd)
  (let ((entries (children-in nd %glossary-entries%)))
    (if (node-list-empty? entries)
        (empty-sosofo)
        (hb "dl" '(("class" "glossentries"))
          (line-end)
          (process-node-list entries)))))

(element glosslist
  (elb "div" (line-end) (glossary-body (current-node))))

;; What a glossary, a division of one or a list of terms holds behind its
;; title: what stands before the entries, the entries, and the
;; bibliography of a glossary behind them.
(define (glossary-body nd)
  (sosofo-append
    (process-node-list (children-except nd (append %division-front% '("glossentry" "bibliography"))))
    (glossary-list nd)
    (process-node-list (children-in nd '("bibliography")))))

(element glossentry (elb "div" (line-end) (process-children)))

;; A term of a glossary: the dt of its entry; in a sentence a piece of
;; the line that leads to its entry -- the one it names (linkend), else
;; the one whose term reads the same (baseform, or its text).
(element glossterm
  (if (equal? (gi (parent (current-node))) "glossentry")
      (elb "dt" (process-children))
      (term-in-line "span")))

(element firstterm (term-in-line "dfn"))

(define (term-in-line name)
  (let* ((nd (current-node))
         (classes (if (and (equal? (gi nd) "firstterm") firstterm-bold) "strong" #f)))
    (if (or (attr-text "linkend" nd) (attr-text "xlink:href" nd))
        (linked (h name (own-attributes nd classes) (process-children)))
        (let ((entry (glossary-entry-for (let ((base (attr-text "baseform" nd)))
                                           (squeezed (if base base (data nd)))))))
          (if (node-list-empty? entry)
              (h name (own-attributes nd classes) (process-children))
              (h "a" (list (list "href" (address-of entry)) (list "class" "glossary-link"))
                (h name (own-attributes nd classes) (process-children))))))))

;; The entry of a glossary whose term reads so; an empty list where the
;; document has none.
;; (Capitals are not looked at: an entry begins with one, and the term
;; in a sentence does not.)
(define (glossary-entry-for text)
  (if (equal? text "")
      (empty-node-list)
      (let ((wanted (in-small text)))
        (let loop ((nl (select-elements (descendants (document-element)) "glossentry")))
          (cond ((node-list-empty? nl) (empty-node-list))
                ((equal? (in-small (squeezed (data (first-child (node-list-first nl) "glossterm")))) wanted)
                 (node-list-first nl))
                (else (loop (node-list-rest nl))))))))

(element glossdef (elb "dd" (process-children)))

;; (in what a term means it is a line of that; else a dd of its own)
(define (glossary-reference word)
  (let ((line (h "i" '() (literal (gentext word) " ")))
        (said (glossary-said)))
    (if (equal? (gi (parent (current-node))) "glossdef")
        (elb "p" line said)
        (elb "dd" (hb "p" '() line said)))))

;; What a see of a glossary says: the entry it names (otherterm), as a
;; link; else its own text -- a link too where an entry reads so.
(define (glossary-said)
  (let* ((nd (current-node))
         (to (target-of (attr "otherterm" nd))))
    (if (node-list-empty? to)
        (let ((entry (glossary-entry-for (squeezed (data nd)))))
          (if (node-list-empty? entry)
              (process-children)
              (link-to-node entry (process-children))))
        (reference-or-content "otherterm"))))

(element glosssee (glossary-reference "see"))
(element glossseealso (glossary-reference "seealso"))
(element (glossentry acronym) (elb "dd" (process-children)))
(element (glossentry abbrev) (elb "dd" (process-children)))
;; (an index term of an entry is found at the entry: html-lib.dsl)
(element (glossentry indexterm) (empty-sosofo))

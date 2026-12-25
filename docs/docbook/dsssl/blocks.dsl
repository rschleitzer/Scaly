;; blocks.dsl -- paragraphs, and what stands between them: admonitions,
;; figures and examples with their titles, quotations, sidebars, notes at
;; the foot.
;;
;; A paragraph is made by the rule of its element. Where it begins an item
;; of a list, a step, an answer, the mark of the item is made in that same
;; rule, before the text: the item's first paragraph is a paragraph like any
;; other, and has its place behind the mark while it is empty.

;; -------------------------------------------------------------- paragraphs

(element para (text-paragraph))
(element simpara (text-paragraph))

(define (text-paragraph)
  (in-language (text-paragraph-itself)))

(define (text-paragraph-itself)
  (let* ((nd (current-node))
         (up (parent nd)))
    (cond ((begins-item? nd)
           (item-paragraph up (process-children)))
          ((and (equal? (gi up) "formalpara")
                (not (empty-element? (title-of up))))
           (make paragraph
             space-before: %para-sep%
             space-after: %para-sep%
             (with-mode run-in (process-node-list (title-of up)))
             (process-children)))
          (else
           (make paragraph
             space-before: %para-sep%
             space-after: %para-sep%
             first-line-start-indent: (if (= %para-indent% %para-indent-firstpara%)
                                          %para-indent%
                                          (if (node-list-empty? (previous-element nd))
                                              %para-indent-firstpara%
                                              %para-indent%))
             keep-with-next?: (leads-to-display? nd)
             (process-children))))))

;; Does this paragraph lead to what follows it? Then the two stay on one
;; page -- the paragraph is not the last of a page with what it announces
;; at the head of the next. It leads to a formula; and to a listing, a
;; list, a figure, a table or an example where it ends with a colon
;; (%lead-in-colon%) or is no longer than %lead-in-max-length% characters:
;; the engine takes ALL of a paragraph that is kept to the next page, so a
;; long one would leave room at the foot of its page.
(define %led-into%
  '("programlisting" "screen" "synopsis" "literallayout" "programlistingco"
    "screenco" "cmdsynopsis" "funcsynopsis" "classsynopsis" "address"
    "itemizedlist" "orderedlist" "variablelist" "simplelist" "procedure"
    "segmentedlist" "calloutlist" "glosslist" "qandaset"
    "figure" "informalfigure" "example" "informalexample" "table"
    "informaltable" "mediaobject" "screenshot" "blockquote"))

(define (leads-to-display? nd)
  (let ((next (next-element nd)))
    (cond ((named? next '("informalequation" "equation")) #t)
          ((not (named? next %led-into%)) #f)
          (else
           (let ((text (data nd)))
             (or (and %lead-in-colon% (ends-with-colon? text))
                 (and %lead-in-max-length%
                      (<= (string-length text) %lead-in-max-length%))))))))

;; Does a text end with a colon, white space behind it or not?
(define (ends-with-colon? text)
  (let loop ((i (- (string-length text) 1)))
    (cond ((< i 0) #f)
          ((member (string-ref text i) '(#\space #\U-0009 #\U-000A #\U-000D)) (loop (- i 1)))
          (else (equal? (string-ref text i) #\:)))))

;; A paragraph with a title that runs into its first line.
(element formalpara
  (make display-group (process-children)))

;; The title where it is run in: bold, and closed with a full stop unless
;; it closes itself.
(mode run-in
  (element title
    (let* ((text (string-trim (data (current-node))))
           (last (if (> (string-length text) 0)
                     (string-ref text (- (string-length text) 1))
                     #\.)))
      (make sequence
        font-weight: 'bold
        (process-children)
        (literal (if (member last %content-title-end-punct%)
                     " "
                     (string-append %default-title-end-punct% " ")))))))

;; Its own rule makes nothing then -- and while the title is empty, the
;; line it will be typed into.
(define (formalpara-title owner)
  (if (empty-element? (current-node))
      (make paragraph
        font-weight: 'bold
        keep-with-next?: #t
        space-before: %para-sep%
        (process-children))
      (empty-sosofo)))

;; ------------------------------------------------------------- admonitions

(element note (admonition))
(element tip (admonition))
(element important (admonition))
(element caution (peril))
(element warning (peril))
(element danger (peril))

;; The word over an admonition the document gives no title: "Note",
;; "Warning".
(define (admonition-word nd)
  (make paragraph
    font-family-name: %admon-font-family%
    font-weight: 'bold
    font-size: (if (peril? nd) %bf-size% (* %bf-size% %smaller-size-factor%))
    quadding: (if (peril? nd) 'center 'start)
    keep-with-next?: #t
    space-after: 0pt
    (if %admon-graphics%
        (make external-graphic
          entity-system-id: ($admon-graphic$ nd)
          display?: #f
          max-width: ($admon-graphic-width$ nd)
          max-height: ($admon-graphic-width$ nd)
          scale: 'max-uniform)
        (empty-sosofo))
    (if (node-list-empty? (title-of nd))
        (literal (if %admon-graphics% " " "") (element-word nd))
        (empty-sosofo))))

(define (admonition-title owner)
  (make paragraph
    font-family-name: %admon-font-family%
    font-weight: 'bold
    font-size: (* %bf-size% %smaller-size-factor%)
    quadding: (if (peril? owner) 'center 'start)
    keep-with-next?: #t
    space-after: 0pt
    (process-children)))

;; A note, a tip, an important remark: indented, under its word.
(define (admonition)
  (let ((nd (current-node)))
    (in-language
      (framed %admon-frame% %frame-thickness%
        (make display-group
          space-before: (if %admon-frame% %frame-margin% %block-sep%)
          space-after: (if %admon-frame% %frame-margin% %block-sep%)
          start-indent: (+ (inherited-start-indent) %admon-indent%)
          end-indent: (+ (inherited-end-indent) (if %admon-frame% %frame-margin% 0pt))
          (if (or %admon-graphics% (node-list-empty? (title-of nd)))
              (with-mode word (process-node-list nd))
              (empty-sosofo))
          (process-children))))))

;; A block in a frame, where one is wanted: a box around it, drawn from
;; page to page. What is in it stands in from the frame by its own indents
;; and by the room its first and its last paragraph ask for.
(define (framed frame? thickness content)
  (if frame?
      (make box
        display?: #t
        box-type: 'border
        line-thickness: thickness
        space-before: %block-sep%
        space-after: %block-sep%
        content)
      content))

;; The word over an admonition without a title is a line the stylesheet
;; writes: made in a mode, so that the paragraph is not the note's own (see
;; lib.dsl, "lines the stylesheet writes").
(mode word
  (default (admonition-word (current-node))))

;; A caution, a warning, a danger: between two lines, its word in the
;; middle.
(define (peril)
  (let ((nd (current-node)))
    (in-language
      (if %admon-frame%
          ;; in a frame, a thicker one
          (framed #t (* 2 %frame-thickness%)
            (make display-group
              space-before: %frame-margin%
              space-after: %frame-margin%
              start-indent: (+ (inherited-start-indent) %admon-indent%)
              end-indent: (+ (inherited-end-indent) %admon-indent%)
              (if (or %admon-graphics% (node-list-empty? (title-of nd)))
                  (with-mode word (process-node-list nd))
                  (empty-sosofo))
              (process-children)))
          (make display-group
            space-before: %block-sep%
            space-after: %block-sep%
            start-indent: (+ (inherited-start-indent) %admon-indent%)
            end-indent: (+ (inherited-end-indent) %admon-indent%)
            (make rule
              orientation: 'horizontal
              line-thickness: 1pt
              space-after: %para-sep%
              keep-with-next?: #t)
            (if (or %admon-graphics% (node-list-empty? (title-of nd)))
                (with-mode word (process-node-list nd))
                (empty-sosofo))
            (process-children)
            (make rule
              orientation: 'horizontal
              line-thickness: 1pt
              space-before: %para-sep%
              keep-with-previous?: #t))))))

;; ---------------------------------------------------------- formal objects

(element figure (formal %figure-title-after%))
(element example (formal %example-title-after%))
(element informalfigure (informal))
(element informalexample (informal))
(element task (informal))
(element screenshot (informal))

;; Several figures (tables, examples) under one title.
(element formalgroup (informal))

;; What a task leaves when it is done: a group of its blocks.
(element result
  (make display-group
    space-before: %para-sep%
    (process-children)))

(define (formal-title owner)
  (make paragraph
    use: heading-style
    font-weight: (if (equal? (gi owner) "table")
                     %table-title-font-weight%
                     %formal-object-title-font-weight%)
    font-size: %bf-size%
    line-spacing: (leading %bf-size%)
    quadding: (if (named? owner '("figure")) 'center 'start)
    space-before: %para-sep%
    space-after: %para-sep%
    keep-with-next?: (if (title-after? owner) #f #t)
    (literal (formal-prefix owner))
    (process-children)))

;; An object with a title: the title over it or under it, by its own
;; rule either way.
(define (formal after?)
  (let* ((nd (current-node))
         (heads (children-in nd '("title" "titleabbrev" "info")))
         (body (children-except nd '("title" "titleabbrev" "info"))))
    (in-language
      (make display-group
        space-before: %block-sep%
        space-after: %block-sep%
        keep: (if (kept-whole? nd) 'page #f)
        (object-rule nd #t)
        (if after?
            (sosofo-append (process-node-list body) (process-node-list heads))
            (process-children))
        (object-rule nd #f)))))

(define (informal)
  (in-language
    (make display-group
      space-before: %block-sep%
      space-after: %block-sep%
      keep: (if (kept-whole? (current-node)) 'page #f)
      (object-rule (current-node) #t)
      (process-children)
      (object-rule (current-node) #f))))

;; Does this object stay on one page? A figure does, with its title: a
;; picture is not divided, and its title belongs under it. (An example or
;; a table goes over as many pages as it needs.)
(define (kept-whole? nd)
  (and (member (gi nd) '("figure" "informalfigure" "screenshot")) #t))

;; Has this object a line over and under it?
(define (object-rules? nd)
  (case (gi nd)
    (("figure") %figure-rules%)
    (("table") %table-rules%)
    (("example") %example-rules%)
    (("equation") %equation-rules%)
    (("informalfigure") %informalfigure-rules%)
    (("informaltable") %informaltable-rules%)
    (("informalexample") %informalexample-rules%)
    (("informalequation") %informalequation-rules%)
    (else #f)))

;; The line over an object (before?) or under it, where it has one.
(define (object-rule nd before?)
  (if (object-rules? nd)
      (make rule
        orientation: 'horizontal
        line-thickness: %object-rule-thickness%
        space-before: (if before? 0pt %para-sep%)
        space-after: (if before? %para-sep% 0pt)
        keep-with-next?: before?
        keep-with-previous?: (not before?))
      (empty-sosofo)))

;; ----------------------------------------------------- quotations, sidebars

;; A quotation set off: indented on both sides, who said it under it at the
;; right.
(element blockquote (quotation 'upright %blockquote-start-indent% %blockquote-end-indent%))
(element epigraph (quotation 'italic %epigraph-start-indent% %epigraph-end-indent%))

(define (quotation posture start end)
  (let ((nd (current-node)))
    (in-language
      (make display-group
        space-before: %block-sep%
        space-after: %block-sep%
        start-indent: (+ (inherited-start-indent) start)
        end-indent: (+ (inherited-end-indent) end)
        font-size: (* %bf-size% %smaller-size-factor%)
        line-spacing: (leading (* %bf-size% %smaller-size-factor%))
        font-posture: posture
        (process-node-list (children-except nd '("attribution")))
        (process-node-list (children-in nd '("attribution")))))))

(element attribution
  (if (set-in-line? (current-node))
      (make sequence (process-children))
      (make paragraph
        quadding: 'end
        font-posture: 'upright
        space-before: 0pt
        (literal "\U-2014; ")
        (process-children))))

;; A sidebar: beside the text in spirit, between two fine lines on the
;; page -- or in a frame (%sidebar-frame%).
(element sidebar
  (in-language
    (if %sidebar-frame%
        (framed #t %frame-thickness%
          (make display-group
            space-before: %frame-margin%
            space-after: %frame-margin%
            start-indent: (+ (inherited-start-indent) 0.8em)
            end-indent: (+ (inherited-end-indent) 0.8em)
            font-size: (* %bf-size% %smaller-size-factor%)
            line-spacing: (leading (* %bf-size% %smaller-size-factor%))
            (process-children)))
        (make display-group
          space-before: %block-sep%
          space-after: %block-sep%
          (make rule
            orientation: 'horizontal
            line-thickness: 0.5pt
            color: %rule-color%
            space-after: %para-sep%
            keep-with-next?: #t)
          (make display-group
            start-indent: (+ (inherited-start-indent) 0.8em)
            end-indent: (+ (inherited-end-indent) 0.8em)
            font-size: (* %bf-size% %smaller-size-factor%)
            line-spacing: (leading (* %bf-size% %smaller-size-factor%))
            (process-children))
          (make rule
            orientation: 'horizontal
            line-thickness: 0.5pt
            color: %rule-color%
            space-before: %para-sep%
            keep-with-previous?: #t)))))

;; --------------------------------------------------------------- footnotes

;; Where a footnote stands, its number; what it holds at the foot of the
;; page it is called on (bop-footnotes), or behind its chapter among the
;; notes.
;;
;; At the foot the engine sets it (page-footnote: a rule over the first of
;; a page, and what does not fit goes on at the foot of the next). What
;; the footnote holds is processed in no mode -- it may be called in a
;; title, which is set in one --, and the group around it says every
;; characteristic of its text anew: a footnote would have the indent, the
;; face, the weight and the colour of the place that calls it else, of an
;; item of a list, a heading, a cell, a link. The first paragraph has the number before it
;; as an item of a list has its mark (lists.dsl). Where a text is shown
;; AGAIN -- in the contents, at the head of a page -- a footnote in it is
;; nothing (labels.dsl, the mode again): it would be called twice.
(declare-flow-object-class page-footnote
  "UNREGISTERED::Sebastian Rahtz//Flow Object Class::page-footnote")
(declare-characteristic footnote-separator-length
  "UNREGISTERED::Dazzle//Characteristic::footnote-separator-length" 144pt)

;; Are there links whose address is said in a footnote? Then a footnote
;; is counted among them (numbers.dsl).
(define (links-noted?)
  (and %footnote-ulinks% bop-footnotes))

;; Is this link one whose address is said in a footnote
;; (%footnote-ulinks%)? One with a text that is not the address.
(define (noted-link? nd)
  (and %footnote-ulinks%
       bop-footnotes
       (equal? (gi nd) "link")
       (attr-text "xlink:href" nd)
       (not (empty-element? nd))
       (not (equal? (string-trim (data nd)) (attr-text "xlink:href" nd)))))

(define (note-mark text)
  (make sequence
    font-size: (* (inherited-font-size) %ss-size-factor%)
    position-point-shift: (* (inherited-font-size) %ss-shift-factor%)
    font-posture: 'upright
    font-weight: 'medium
    (literal text)))

;; What stands at the foot of the page: as the text of the body is set,
;; smaller.
(define (at-the-foot content)
  (make page-footnote
    footnote-separator-length: (* 0.3 %text-width%)
    color: (rgb 0 0 0)
    (make display-group
      color: (rgb 0 0 0)
      start-indent: (+ %body-start-indent% %list-indent%)
      end-indent: 0pt
      first-line-start-indent: 0pt
      quadding: 'start
      font-family-name: %body-font-family%
      font-size: (* %bf-size% %footnote-size-factor%)
      line-spacing: (leading (* %bf-size% %footnote-size-factor%))
      font-weight: 'medium
      font-posture: 'upright
      content)))

(element footnote
  (if bop-footnotes
      (make sequence
        (note-mark (footnote-number (current-node)))
        (at-the-foot (with-mode #f (process-children))))
      (make link
        destination: (node-list-address (current-node))
        (note-mark (footnote-number (current-node))))))

(element footnoteref
  (let ((to (target-of (attr "linkend"))))
    (if (and (not (node-list-empty? to)) (equal? (gi to) "footnote"))
        (make link
          destination: (node-list-address to)
          (note-mark (footnote-number to)))
        (note-mark (gentext "xref-missing")))))

;; The footnote of a link that has one: its number behind the link, the
;; address at the foot of the page. (A line the stylesheet writes: made
;; in a mode, see lib.dsl.)
(define (link-note nd)
  (if (noted-link? nd)
      (make sequence
        (note-mark (footnote-number nd))
        (at-the-foot (with-mode link-note (process-node-list nd))))
      (empty-sosofo)))

(mode link-note
  (default
    (make paragraph
      start-indent: (+ %body-start-indent% %list-indent%)
      first-line-start-indent: (- %list-indent%)
      (make line-field
        field-width: %list-indent%
        (literal (footnote-number (current-node)) "."))
      (address-text "" (attr-text "xlink:href" (current-node)) ""))))

;; The notes of a component, behind its text, where they are not at the
;; foot of their pages.
(define (notes-of nd)
  (if (or bop-footnotes (inside? nd %components%))
      (empty-sosofo)
      (let ((notes (select-elements (descendants nd) "footnote")))
        (if (node-list-empty? notes)
            (empty-sosofo)
            (make display-group
              space-before: (* 2 %block-sep%)
              font-size: (* %bf-size% %footnote-size-factor%)
              line-spacing: (leading (* %bf-size% %footnote-size-factor%))
              (make rule
                orientation: 'horizontal
                length: (* 0.3 %text-width%)
                line-thickness: 0.5pt
                space-after: %para-sep%
                keep-with-next?: #t)
              (note-texts notes))))))

;; The texts of these footnotes. What a footnote holds is processed as any
;; paragraph is, not in a mode: it is the place of its text, and one that
;; is empty yet has its place too.
(define (note-texts notes)
  (let loop ((rest notes) (out (empty-sosofo)))
    (if (node-list-empty? rest)
        out
        (loop (node-list-rest rest)
              (sosofo-append out
                (make display-group
                  start-indent: (+ %body-start-indent% %list-indent%)
                  (process-node-list (children (node-list-first rest)))))))))

;; ------------------------------------------------------------------ remarks

;; An editor's remark: in a line where it stands in one, else a paragraph.
(element remark
  (if %show-comments%
      (if (set-in-line? (current-node))
          (make sequence
            font-posture: 'italic
            (process-children))
          (make paragraph
            font-posture: 'italic
            space-before: %para-sep%
            space-after: %para-sep%
            (process-children)))
      (empty-sosofo)))

;; ------------------------------------------------------------------ others

;; An annotation -- a note on something else in the document -- is set
;; where it stands (%show-annotations%): what a page does not show cannot
;; be edited on it.
(element annotation
  (if %show-annotations%
      (make display-group
        space-before: %para-sep%
        space-after: %para-sep%
        start-indent: (+ (inherited-start-indent) %admon-indent%)
        font-size: (* %bf-size% %smaller-size-factor%)
        font-posture: 'italic
        (process-children))
      (empty-sosofo)))
;; ------------------------------------------------------------- index terms

;; An index term is nothing on the page of a book. Shown
;; (%show-indexterms%) it stands where it is in the text, small, in a
;; colour of its own, between single angle marks (written here as
;; brackets: this file is read as SGML, and an angle before a letter is
;; markup in a comment too):
;;
;;   [tides, spring; see also moon]    what it is filed under
;;   [tides ...]   [... tides]         where a range begins, and where it
;;                                     ends: the term of its beginning
;;                                     shown again
;;   [tides @ c1 c2]                   the elements it names (zone)
;;
;; Its parts are pieces of that line, each by its own rule, so each has
;; its place also while it is empty. An index term that does not stand in
;; a line -- between two paragraphs -- is a line of its own; it holds no
;; paragraphs, so the paragraph is its own.
(define %indexterm-color%
  (if %indexterm-color-rgb%
      (rgb (car %indexterm-color-rgb%) (cadr %indexterm-color-rgb%) (caddr %indexterm-color-rgb%))
      #f))

(define (indexterm-shown nd)
  (let ((class (attr "class" nd))
        (zone (attr-text "zone" nd))
        (start (target-of (attr "startref" nd))))
    (make sequence
      font-family-name: %admon-font-family%
      font-size: (* (inherited-font-size) 0.75)
      font-weight: 'medium
      font-posture: 'upright
      color: (if %indexterm-color% %indexterm-color% (inherited-color))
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
      (literal "\U-203A;"))))

(element indexterm
  (cond ((not %show-indexterms%) (empty-sosofo))
        ((set-in-line? (current-node)) (indexterm-shown (current-node)))
        (else
         (make paragraph
           quadding: 'start
           (indexterm-shown (current-node))))))

;; What stands between the parts: a comma before what is filed under
;; another, a semicolon before a reference to another entry.
(define (indexterm-part before)
  (make sequence
    (if (node-list-empty? (previous-element (current-node)))
        (empty-sosofo)
        (literal before))
    (process-children)))

(define (indexterm-reference word)
  (make sequence
    (if (node-list-empty? (previous-element (current-node)))
        (empty-sosofo)
        (literal "; "))
    (make sequence
      font-posture: 'italic
      (literal (gentext word) " "))
    (process-children)))

(element primary (indexterm-part ""))
(element secondary (indexterm-part ", "))
(element tertiary (indexterm-part ", "))
(element see (indexterm-reference "index-see"))
(element seealso (indexterm-reference "index-seealso"))
(element anchor (make sequence (empty-sosofo)))

<!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN" [
<!ENTITY dazy.dsl SYSTEM "../docbook/dsssl/dazy.dsl" CDATA DSSSL>
]>
<!--
    scaly-print.dsl: the books of Scaly as PDF, The Scaly Programming
    Language (scaly-spec.xml) and Machine Learning with Scaly in English
    and in German (scaly-ml.xml, scaly-ml.de.xml), set by the Scaly
    DSSSL engine with the dazy stylesheets for DocBook, of which docbook/
    is a copy (docbook/dazy.outfit says its version):

      dazzle -t pdf -o book.pdf -d dsssl/scaly-print.dsl docbook/xml.dcl book.xml

    (docs/books.sh runs it, with the fonts of book/fonts laid before the
    engine.) A stylesheet over dazy.dsl: here is only what these books
    want otherwise: one flow of chapters under their numbers, their text
    face, their green, the box that sends a
    reader to a page, a picture beside a formula, a nonterminal of the
    grammar as a link to its production. Everything else, the index at
    the back of each book included, is dazy.dsl's.
-->
<style-sheet>
<style-specification use="dazy">
<style-specification-body>

;; ------------------------------------------------------------- parameters

;; One flow, as these books have always been printed: a chapter begins
;; where the one before it ends, and the title of the book stands at the
;; head of every page.
(define %component-pages% #f)

;; "3 Title" and "3.2 Title": the number, a space, the title.
(define %component-label-with-name% #f)
(define %label-title-sep% " ")

;; The text in Latin Modern Roman, the family of the formulas: its files
;; are in book/fonts, so the text is set in the same face on every
;; machine. (A machine that is not given them sets the text in its usual
;; serif face.)
(define %body-font-family% "LM Roman 10")

;; Links in the green of the books' web pages (book/book.css).
(define %link-color-rgb% '(0.016 0.47 0.34))

;; A picture is named with its extension; one without is a PNG.
(define %graphic-default-extension% "png")

;; A picture of its own is as wide as the text and never higher than
;; this: the pictures of the books are square, and a page holds one with
;; the text that tells of it.
(define %graphic-max-height% 90mm)

;; -------------------------------------------------------------- rules

(define %accent-faint% (rgb 0.925 0.992 0.96))
(define %accent% (rgb 0.016 0.47 0.34))

;; A sidebar that asks the reader to try something (role="tryit"): on a
;; faint green ground, its word above. The ground is the one cell of a
;; table, whose background the engine paints behind all of the cell; any
;; other sidebar is dazy.dsl's.
(element sidebar
  (if (equal? (attr "role") "tryit")
      (make table
        space-before: %block-sep%
        space-after: %block-sep%
        (make table-column
          column-number: 1
          width: (table-unit 1))
        (make table-row
          (make table-cell
            cell-background?: #t
            background-color: %accent-faint%
            cell-before-row-margin: 5pt
            cell-after-row-margin: 6pt
            cell-before-column-margin: 8pt
            cell-after-column-margin: 8pt
            start-indent: 0pt
            end-indent: 0pt
            (with-mode try-it (process-node-list (current-node)))
            (process-children))))
      (make display-group
        space-before: %block-sep%
        space-after: %block-sep%
        start-indent: (+ (inherited-start-indent) 0.8em)
        font-size: (* %bf-size% %smaller-size-factor%)
        (process-children))))

;; Its word is a line the stylesheet writes, and so it is made in a mode:
;; the sidebar holds paragraphs and is none itself (docbook/dsssl/lib.dsl).
(mode try-it
  (default
    (make paragraph
      font-family-name: %title-font-family%
      font-weight: 'bold
      font-size: (* %bf-size% 0.8)
      color: %accent%
      keep-with-next?: #t
      (literal (if (equal? (language-of) "de") "AUSPROBIEREN" "TRY IT")))))

;; A formula with a picture beside it (role="beside"): on paper the
;; formula, then the picture, small.
(element (informalfigure mediaobject)
  (if (equal? (attr "role" (parent (current-node))) "beside")
      (let ((data (picture-of (current-node))))
        (if (and (not (node-list-empty? data)) (picture-file data))
            (make external-graphic
              entity-system-id: (picture-file data)
              display?: #t
              display-alignment: 'center
              max-width: 55mm
              max-height: 70mm
              scale: 'max-uniform)
            (empty-sosofo)))
      (make display-group
        space-before: %para-sep%
        space-after: %para-sep%
        (process-node-list (object-of (picture-of (current-node)))))))

;; A nonterminal of the grammar leads to the production that defines it
;; (def: the xml:id of the production), on paper as on the pages.
(element (rhs nonterminal)
  (let ((to (target-of (attr "def")))
        (name (make sequence
                font-posture: 'italic
                (process-children))))
    (if (node-list-empty? to)
        name
        (link-to-node to name))))

</style-specification-body>
</style-specification>
<external-specification id="dazy" document="dazy.dsl">
</style-sheet>

<!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN" [
<!ENTITY dazy.dsl SYSTEM "dazy.dsl" CDATA DSSSL>
]>
<!--
    scaly.dsl: a stylesheet of one's own over dazy.dsl. The look of the
    books about the Scaly programming language, as an example of the three
    things such a stylesheet does: it defines parameters again, it defines
    a procedure of the stylesheet again, and it has rules of its own for
    some elements. Everything else is dazy.dsl's.

      dazzle -t pdf -o book.pdf -d scaly.dsl xml.dcl book.xml

    Copyright (c) 2026 Ralf Schleitzer. MIT: the text is the file
    LICENSE of the outfit, in the directory above this one.
-->
<style-sheet>
<style-specification use="dazy">
<style-specification-body>

;; ------------------------------------------------------------- parameters

;; One flow: a chapter begins where the one before it ends, and the title
;; of the book stands at the head of every page.
(define %component-pages% #f)

;; "3 Title" and "3.2 Title": the number, a space, the title.
(define %component-label-with-name% #f)
(define %label-title-sep% " ")

;; The text in Latin Modern, the family of the formulas (a machine that
;; has not got it sets the text in its usual serif face).
(define %body-font-family% "LM Roman 10")

;; Links in the green of the books' web pages.
(define %link-color-rgb% '(0.016 0.47 0.34))

(define %graphic-default-extension% "png")
(define %graphic-max-height% 90mm)

;; ------------------------------------------------- a procedure defined again

;; The word over a note, in capitals and with its number: "NOTE 7". (The
;; rule for a note calls it in a mode, as every line the stylesheet
;; writes; here only what the line says is other.)
(define (admonition-word nd)
  (make paragraph
    font-family-name: %admon-font-family%
    font-weight: 'bold
    font-size: (* %bf-size% 0.8)
    keep-with-next?: #t
    space-after: 0pt
    (literal (if (equal? (language-of nd) "de") "ANMERKUNG " "NOTE ")
             (number->string (element-number nd)))))

;; -------------------------------------------------------------- rules

(define %accent-faint% (rgb 0.925 0.992 0.96))
(define %accent% (rgb 0.016 0.47 0.34))

;; A sidebar that asks the reader to try something (role="tryit"): on a
;; faint green ground, its word above. The ground is the one cell of a
;; table, whose background the engine paints behind all of the cell; any
;; other sidebar is dazy.dsl's, between two lines.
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
;; the sidebar holds paragraphs and is none itself (see lib.dsl).
(mode try-it
  (default
    (make paragraph
      font-family-name: %title-font-family%
      font-weight: 'bold
      font-size: (* %bf-size% 0.8)
      color: %accent%
      keep-with-next?: #t
      (literal (if (equal? (language-of) "de") "AUSPROBIEREN" "TRY IT")))))

;; A formula with a picture beside it (role="beside"): the picture small.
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

</style-specification-body>
</style-specification>
<external-specification id="dazy" document="dazy.dsl">
</style-sheet>

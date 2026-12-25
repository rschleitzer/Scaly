<!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN">
<style-sheet>
<style-specification>
<style-specification-body>
;; The page of the letter at the head of scaly.io/dazy/: the stylesheet of
;; dazy's sample letter (tests/data/letter.dsl) in another size and face.
;; Every element of the document type sets its text once; the mark of an
;; item is text the document has not.
(element letter
  (make simple-page-sequence
    page-width: 130mm page-height: 92mm
    left-margin: 14mm right-margin: 14mm top-margin: 12mm bottom-margin: 11mm
    font-family-name: "Times" font-size: 10.5pt line-spacing: 13.5pt
    (process-children)))
(element head
  (make paragraph font-family-name: "Helvetica" font-size: 15pt line-spacing: 19pt
    font-weight: 'bold space-after: 6pt
    (process-children)))
(element p
  (make paragraph space-after: 5pt
    quadding: (let ((a (attribute-string "align")))
                (cond ((equal? a "center") 'center) ((equal? a "right") 'end) ((equal? a "left") 'start) (else 'justify)))
    start-indent: (let ((i (attribute-string "indent"))) (if i (* (string->number i) 8mm) 0mm))
    (process-children)))
(element b (make sequence font-weight: 'bold (process-children)))
(element i (make sequence font-posture: 'italic (process-children)))
(element br (make paragraph-break))
(element ul (process-children))
(element ol (process-children))
(element (ul li)
  (make paragraph start-indent: 7mm space-after: 2pt
    (literal "\U-2022; ")
    (process-children)))
(element (ol li)
  (make paragraph start-indent: 7mm space-after: 2pt
    (literal (string-append (number->string (child-number)) ". "))
    (process-children)))
;; A table: its cells are paragraphs side by side, with borders where the
;; table says so. A cell without content is set with a space that is not
;; broken at, so that its row has the height of a line.
(define (framed?) (equal? (attribute-string "border" (ancestor "table" (current-node))) "yes"))
(element table (make table space-after: 5pt (process-children)))
(element row (make table-row (process-children)))
(element cell
  (make table-cell
    cell-before-row-border: (framed?) cell-after-row-border: (framed?)
    cell-before-column-border: (framed?) cell-after-column-border: (framed?)
    (make paragraph start-indent: 1mm end-indent: 1mm
      (if (node-list-empty? (children (current-node))) (literal "\U-00A0;") (process-children)))))
(element list (process-children))
(element item
  (make paragraph start-indent: 7mm space-after: 2pt
    (literal (string-append (attribute-string "mark") ". "))
    (process-children)))
</style-specification-body>
</style-specification>
</style-sheet>

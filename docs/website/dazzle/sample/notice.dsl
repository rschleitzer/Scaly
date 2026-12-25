<!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN">
<style-sheet>
<style-specification>
<style-specification-body>
;; A value with a name: Scheme, as all of a stylesheet is.
(define green
  (color (color-space "ISO/IEC 10179:1996//Color-Space Family::Device RGB")
         0.02 0.47 0.34))

;; The document's element makes the pages. What it says of the text
;; -- a font, a size -- is inherited by everything in it.
(element notice
  (make simple-page-sequence
    page-width: 148mm  page-height: 105mm
    left-margin: 16mm  right-margin: 16mm
    top-margin: 14mm   bottom-margin: 12mm
    font-family-name: "Times" font-size: 11pt line-spacing: 14.5pt
    (process-children)))

(element title
  (make paragraph
    font-family-name: "Helvetica" font-weight: 'bold
    font-size: 19pt line-spacing: 23pt space-after: 8pt color: green
    (process-children)))

(element p
  (make paragraph quadding: 'justify space-after: 7pt
    (process-children)))

(element em
  (make sequence font-posture: 'italic
    (process-children)))

;; A step has its number before it: the engine counts, not the author.
(element step
  (make paragraph start-indent: 7mm first-line-start-indent: -7mm space-after: 3pt
    (make line-field field-width: 7mm
      (literal (number->string (child-number)) "."))
    (process-children)))

(element remark
  (make box display?: #t box-type: 'border
    color: green line-thickness: 0.6pt space-before: 9pt
    (make paragraph font-family-name: "Helvetica" font-size: 9pt line-spacing: 12pt
      start-indent: 3mm end-indent: 3mm space-before: 2.5mm space-after: 2.5mm
      (process-children))))
</style-specification-body>
</style-specification>
</style-sheet>

<!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN" [
<!ENTITY dazy.dsl SYSTEM "dazy.dsl" CDATA DSSSL>
]>
<!--
    standard.dsl: a second stylesheet over dazy.dsl. The look of an
    international standard: clauses numbered without a word before the
    number, notes and examples run in under "NOTE n" and "EXAMPLE n",
    productions as "[n] name = alternative | alternative".

    Copyright (c) 2026 Ralf Schleitzer. MIT: the text is the file
    LICENSE of the outfit, in the directory above this one.
-->
<style-sheet>
<style-specification use="dazy">
<style-specification-body>

(define %component-pages% #f)
(define %component-label-with-name% #f)
(define %label-title-sep% " ")
(define %toc-section-depth% 3)

;; A note: smaller, and its first paragraph begins "NOTE n". The rule is
;; the paragraph's own, so the paragraph is one to the editor.
(element note
  (make display-group
    space-before: %para-sep%
    space-after: %para-sep%
    font-size: (* %bf-size% 0.85)
    line-spacing: (leading (* %bf-size% 0.85))
    (process-children)))

(element (note para)
  (make paragraph
    space-before: %para-sep%
    space-after: %para-sep%
    (if (node-list-empty? (previous-element (current-node)))
        (literal "NOTE " (number->string (element-number (parent (current-node)))) " ")
        (empty-sosofo))
    (process-children)))

;; An example without a title: "EXAMPLE n" over it. The line is one the
;; stylesheet writes, and so it is made in a mode: the example holds
;; paragraphs and is none itself (see lib.dsl).
(element informalexample
  (make display-group
    space-before: %para-sep%
    space-after: %para-sep%
    (with-mode example-word (process-node-list (current-node)))
    (process-children)))

(mode example-word
  (default
    (make paragraph
      keep-with-next?: #t
      space-after: 3pt
      (literal "EXAMPLE " (number->string (element-number (current-node)))))))

;; A production: "[n] name = what it is", the alternatives one after the
;; other with a bar between them where the document breaks the line.
(element lhs
  (make sequence
    (process-children)))

(element rhs
  (make sequence
    (literal " = ")
    (process-children)))

(element (rhs sbr)
  (make sequence
    (literal " | ")))

(element (rhs nonterminal)
  (linked
    (make sequence
      font-posture: 'italic
      font-weight: (if (equal? (attr "role") "strong") 'bold 'medium)
      (process-children))))

</style-specification-body>
</style-specification>
<external-specification id="dazy" document="dazy.dsl">
</style-sheet>

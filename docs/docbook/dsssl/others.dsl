;; others.dsl -- every element no rule was written for.
;;
;; DocBook has some four hundred elements, and a rule of its own for each
;; is not needed to set them so that they can be read and edited: what an
;; element is on the page follows from what the document type lets it hold
;; and from where it stands. One that holds text is a paragraph, or a
;; piece of the line where it stands in text; one that holds elements is a
;; group of what they are; one that holds nothing is nothing. The names
;; come from the DTD (names.dsl).

;; Parts of a name, of an affiliation, of an address in a line have a
;; space between them where the document has none.
(element affiliation
  (if (set-in-line? (current-node))
      (make sequence (literal " ") (spaced-children ", "))
      (make paragraph (spaced-children ", "))))

(element publisher
  (if (set-in-line? (current-node))
      (make sequence (spaced-children ", "))
      (titlepage-line %bf-size% (spaced-children ", "))))

(element confgroup
  (if (set-in-line? (current-node))
      (make sequence (spaced-children ", "))
      (make paragraph (spaced-children ", "))))

(default
  (let* ((nd (current-node))
         (g (gi nd)))
    (cond ((starts-with? g "mml:") (process-children))
          ((member g %empty-elements%) (empty-sosofo))
          ((set-in-line? nd)
           (linked (make sequence (process-children))))
          ((member g %text-elements%)
           (make paragraph
             space-before: %para-sep%
             space-after: %para-sep%
             (process-children)))
          (else
           (make display-group
             (process-children))))))

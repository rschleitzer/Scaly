;; people.dsl -- the names of persons and what stands with them: where
;; they work, where they live, what they contributed.

;; ------------------------------------------------------------------ names

;; The name of a person. Written out in the document -- text with or
;; without parts in it -- it is set as it stands. Made of parts alone it
;; is put together: the honorific, the first names, the middle name
;; (%author-othername-in-middle%), the surname, the lineage, a space
;; between them.
(element personname
  (let ((nd (current-node)))
    (if (or (own-text? nd) (node-list-empty? (children-in nd %name-parts%)))
        (linked (make sequence (process-children)))
        (linked (make sequence (name-in-order nd))))))

;; An honorific has its point behind it where the document gives it none.
(element honorific
  (let* ((text (string-trim (data (current-node))))
         (n (string-length text)))
    (make sequence
      (process-children)
      (if (and (> n 0)
               (> (string-length %honorific-punctuation%) 0)
               (not (ends-with? text %honorific-punctuation%)))
          (literal %honorific-punctuation%)
          (empty-sosofo)))))

(element firstname (plain))
(element givenname (plain))
(element surname (plain))
(element othername (plain))
(element lineage (plain))
(element authorinitials (plain))

;; What somebody contributed, and a few words about a person.
(element contrib (plain))
(element personblurb
  (make display-group
    space-before: %para-sep%
    space-after: %para-sep%
    font-size: (* %bf-size% %smaller-size-factor%)
    (process-children)))

;; ------------------------------------------------------------- affiliation

(element shortaffil (plain))
(element orgdiv (plain))

;; ---------------------------------------------------------------- address

;; The parts of an address are pieces of its lines; the lines are the
;; document's.
(element street (plain))
(element pob (plain))
(element postcode (plain))
(element city (plain))
(element state (plain))
(element country (plain))
(element phone (plain))
(element fax (plain))
(element otheraddr (plain))

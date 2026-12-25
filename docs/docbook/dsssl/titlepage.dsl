;; titlepage.dsl -- the title pages of a set, a book, a part, a reference,
;; and what stands at the head of an article.
;;
;; A title page shows the title, the subtitle and what the info holds: on
;; its front (recto) what the first list names, on its back (verso) what
;; the second names. What both name -- the title, the authors -- has its
;; place on the front and is shown again on the back; what neither names
;; is set on the back too (%titlepage-shows-rest%), so nothing an author
;; wrote into an info is on no page. Each element is set by its own rule;
;; within the front and the back they stand in the order of the document
;; (%titlepage-in-info-order%) or in that of the list.
;;
;; A stylesheet over this one defines a list again to say what a page
;; shows: the lists, and what is chosen by them, are in structure.dsl.

;; ------------------------------------------------------------- the pages

;; The title page of this element: its front, and its back where there is
;; something for it.
(define (titlepage owner)
  (let* ((all (not-chosen (titlepage-candidates owner) %titlepage-never%))
         (recto (recto-names owner))
         (verso (verso-names owner))
         (front (chosen all recto))
         (behind (not-chosen all recto))
         (listed (chosen behind verso))
         (rest (if %titlepage-shows-rest% (not-chosen behind verso) (empty-node-list)))
         (again (chosen front verso)))
    (sosofo-append
      (process-node-list front)
      (if (and (node-list-empty? listed) (node-list-empty? rest))
          (empty-sosofo)
          (if (named? owner '("set" "book"))
              (make display-group
                break-before: 'page
                (with-mode verso-again (process-node-list again))
                (process-node-list listed)
                (process-node-list rest))
              (make display-group
                (process-node-list listed)
                (process-node-list rest)))))))

;; On the back of a title page the title and the authors are said again,
;; small: their place is the front. (Lines the stylesheet writes, of the
;; document's text shown again.)
(mode verso-again
  (element title
    (make paragraph
      font-family-name: %title-font-family%
      font-weight: 'bold
      font-size: (HSIZE 2)
      line-spacing: (leading (HSIZE 2))
      quadding: 'start
      space-after: %para-sep%
      (with-mode again (process-node-list (children (current-node))))))
  (element subtitle
    (make paragraph
      font-family-name: %title-font-family%
      font-size: (HSIZE 1)
      quadding: 'start
      space-after: %para-sep%
      (with-mode again (process-node-list (children (current-node))))))
  (element authorgroup (process-children))
  (element mediaobject (empty-sosofo))
  (default
    (make paragraph
      quadding: 'start
      (with-mode again (process-node-list (children (current-node)))))))

;; media.dsl -- pictures.
;;
;; Of the objects of a mediaobject the first picture the engine can show
;; is shown (PNG, JPEG, SVG); where there is none, the text that stands
;; for it. A mediaobject with nothing in it yet is nothing on the page,
;; and no error.

(define %picture-extensions% '("png" "jpg" "jpeg" "svg" "PNG" "JPG" "JPEG" "SVG"))

(define (showable? data)
  (let ((file (picture-file data)))
    (and file (member (extension-of file) %picture-extensions%) #t)))

;; The picture itself: as wide as it says, else as wide as the text -- as
;; the column it stands in, where the text is in columns --, never higher
;; than %graphic-max-height%.
(define (picture data display?)
  (let* ((file (picture-file data))
         (percent (number-of (attr "scale" data) #f))
         (width (let ((w (length-of (attr "width" data))))
                  (if w w (length-of (attr "contentwidth" data)))))
         (depth (let ((d (length-of (attr "depth" data))))
                  (if d d (length-of (attr "contentdepth" data)))))
         (align (attr "align" data)))
    (cond ((not file) (empty-sosofo))
          ((and percent (> percent 0))
           (make external-graphic
             entity-system-id: file
             display?: display?
             display-alignment: (picture-alignment align)
             scale: (/ percent 100)))
          (display?
           (make external-graphic
             entity-system-id: file
             display?: #t
             display-alignment: (picture-alignment align)
             max-width: (if (and width (< width (- (text-column-width data) (inherited-start-indent) (inherited-end-indent))))
                            width
                            (- (text-column-width data) (inherited-start-indent) (inherited-end-indent)))
             max-height: (if depth depth %graphic-max-height%)
             scale: 'max-uniform))
          (else
           (make external-graphic
             entity-system-id: file
             display?: #f
             max-width: (if width width (* 3 (inherited-font-size)))
             max-height: (if depth depth (* 1.2 (inherited-font-size)))
             scale: 'max-uniform)))))

(define (picture-alignment said)
  (cond ((equal? said "left") 'start)
        ((equal? said "right") 'end)
        (else 'center)))

(element mediaobject
  (let* ((nd (current-node))
         (data (picture-of nd)))
    (make display-group
      space-before: %para-sep%
      space-after: %para-sep%
      (if (node-list-empty? data)
          (process-node-list (children-in nd '("textobject")))
          (process-node-list (object-of data)))
      (process-node-list (children-in nd '("caption"))))))

(element inlinemediaobject
  (let* ((nd (current-node))
         (data (picture-of nd)))
    (if (node-list-empty? data)
        (make sequence (process-node-list (children-in nd '("textobject"))))
        (make sequence (process-node-list (object-of data))))))

;; Only the object chosen is processed, and its data is the picture.
(element imageobject (process-children))
(element (imageobject info) (empty-sosofo))
(element imagedata
  (picture (current-node) (not (inside? (current-node) '("inlinemediaobject")))))

(element imageobjectco (process-children))
;; What cannot be on paper: a film, a sound, and what is said of them.
(element videoobject (empty-sosofo))
(element audioobject (empty-sosofo))
(element videodata (empty-sosofo))
(element audiodata (empty-sosofo))
(element textdata (empty-sosofo))
(element multimediaparam (empty-sosofo))

;; The text that stands for a picture: its blocks, or its phrase.
(element textobject
  (if (set-in-line? (current-node))
      (make sequence (process-children))
      (make display-group (process-children))))

(element (textobject phrase)
  (if (inside? (current-node) '("inlinemediaobject"))
      (make sequence (process-children))
      (make paragraph (process-children))))

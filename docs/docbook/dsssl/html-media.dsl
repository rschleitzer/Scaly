;; html-media.dsl -- pictures, films, sounds and mathematics in HTML.
;;
;; Of the objects of a mediaobject the first picture a browser shows is
;; the img of the page, by the address the document says: the files
;; themselves are not touched, and lie where the pages find them
;; (%html-media-base%). What the document says in the place of a picture
;; -- its alt, the phrase of a textobject -- is the img's alt. A film or
;; a sound is a video or an audio; a mediaobject with nothing of the
;; kind is its text.

(define %html-picture-extensions%
  '("png" "jpg" "jpeg" "gif" "svg" "webp" "avif" "apng" "bmp"
    "PNG" "JPG" "JPEG" "GIF" "SVG" "WEBP" "AVIF" "APNG" "BMP"))

;; (asked by picture-of, structure.dsl)
(define (showable? data)
  (let ((file (picture-file data)))
    (and file (member (extension-of file) %html-picture-extensions%) #t)))

;; The address of a file as a page says it: as the document says it
;; where that is an address of its own ("https://...", "/fig/a.png", a
;; fragment); else from where the pages lie.
(define (media-address file)
  (if (or (starts-with? file "/")
          (starts-with? file "#")
          (let loop ((i 0))
            (cond ((= i (string-length file)) #f)
                  ((equal? (string-ref file i) #\:) #t)
                  ((equal? (string-ref file i) #\/) #f)
                  (else (loop (+ i 1))))))
      file
      (string-append (media-base) file)))

(define (media-base)
  (cond (%html-media-base% %html-media-base%)
        ((and %html-dir% (not (starts-with? %html-dir% "/")))
         (let loop ((parts (path-parts %html-dir%)) (out ""))
           (if (null? parts) out (loop (cdr parts) (string-append out "../")))))
        (else "")))

;; What stands for a picture where it is not seen: the alt of its
;; mediaobject, else the phrase of a textobject, else nothing.
(define (alt-of media)
  (if (node-list-empty? media)
      ""
      (let ((alt (first-child media "alt")))
        (if (node-list-empty? alt)
            (let ((phrase (select-elements (descendants media) "phrase")))
              (if (and (not (node-list-empty? phrase))
                       (equal? (gi (parent (node-list-first phrase))) "textobject"))
                  (text-of (node-list-first phrase))
                  ""))
            (text-of alt)))))

(define (media-of nd)
  (ancestor-named nd '("mediaobject" "inlinemediaobject")))

(element imagedata
  (let* ((nd (current-node))
         (file (picture-file nd))
         (width (let ((w (css-length (attr "width" nd))))
                  (if w w (css-length (attr "contentwidth" nd)))))
         (depth (let ((d (css-length (attr "depth" nd))))
                  (if d d (css-length (attr "contentdepth" nd))))))
    (if file
        (void "img" (list (list "id" (attr-text "xml:id" nd))
                          (list "src" (media-address file))
                          (list "alt" (alt-of (media-of nd)))
                          (list "style" (styles (if width (string-append "width: " width) #f)
                                                (if depth (string-append "height: " depth) #f)))))
        (empty-sosofo))))

(define (played name data)
  (let ((file (if (node-list-empty? data) #f (attr-text "fileref" data))))
    (if file
        (h name (list (list "controls" "controls") (list "src" (media-address file))))
        (empty-sosofo))))

;; What a mediaobject shows: its picture; else its film or its sound;
;; else the text that stands for them.
(define (media-shown nd)
  (let ((data (picture-of nd))
        (video (select-elements (descendants nd) "videodata"))
        (audio (select-elements (descendants nd) "audiodata")))
    (cond ((not (node-list-empty? data)) (process-node-list (object-of data)))
          ((not (node-list-empty? video)) (played "video" (node-list-first video)))
          ((not (node-list-empty? audio)) (played "audio" (node-list-first audio)))
          (else (process-node-list (children-in nd '("textobject")))))))

(element mediaobject
  (let* ((nd (current-node))
         (data (picture-of nd))
         (align (if (node-list-empty? data) #f (attr "align" data))))
    (elb-with "div" (list (list "style" (horizontal-style align)))
      (media-shown nd)
      (process-node-list (children-in nd '("caption"))))))

(element inlinemediaobject
  (el "span" (media-shown (current-node))))

(element imageobject (process-children))
(element (imageobject info) (empty-sosofo))
(element imageobjectco (elb "div" (process-children)))
(element videoobject (empty-sosofo))
(element audioobject (empty-sosofo))
(element videodata (empty-sosofo))
(element audiodata (empty-sosofo))
(element textdata (empty-sosofo))
(element multimediaparam (empty-sosofo))
(element alt (empty-sosofo))

;; The text that stands for a picture: its blocks, or its phrase.
(element textobject
  (if (or (set-in-line? (current-node)) (inside? (current-node) '("inlinemediaobject")))
      (el "span" (line-of-it))
      (elb "div" (process-children))))

;; What an element holds, in a line: its text and the elements in it --
;; or its text alone where it holds blocks, which a line of HTML does not
;; take.
(define (line-of-it)
  (if (text-only? (current-node))
      (process-children)
      (literal (text-of (current-node)))))

(element (textobject phrase)
  (if (inside? (current-node) '("inlinemediaobject"))
      (el "span" (process-children))
      (elb "p" (process-children))))

;; ------------------------------------------------------------ mathematics

;; An equation on a line of its own, with its number behind it where it
;; has a title or equations are numbered.
(define (displayed-equation number)
  (let ((nd (current-node)))
    (elb "figure"
      (line-end)
      (process-node-list (children-in nd '("title")))
      (hb "div" '(("class" "math"))
        (process-node-list (children-except nd '("title" "titleabbrev" "info" "alt" "caption")))
        (if number
            (h "span" '(("class" "label")) (literal "(" number ")"))
            (empty-sosofo)))
      (process-node-list (children-in nd '("caption"))))))

(element equation (displayed-equation (label-of (current-node))))
(element informalequation (displayed-equation #f))
(element inlineequation (el "span" (process-children)))
(element mathphrase (el "span" (process-children)))

;; MathML is passed on as MathML, which a browser sets: every element by
;; its name without the prefix, with the attributes the document type
;; knows (%html-mathml%; #f: the text of the formula alone).
(define %mathml-attributes%
  '("display" "mathvariant" "stretchy" "form" "fence" "separator" "lspace"
    "rspace" "largeop" "movablelimits" "accent" "accentunder"
    "linethickness" "width" "height" "depth" "columnalign" "columnspacing"
    "rowspacing" "displaystyle" "scriptlevel"))

(define (mathml #!optional (more '()))
  (let* ((nd (current-node))
         (g (gi nd))
         (name (substring g 4 (string-length g))))
    (if %html-mathml%
        (h name (append (list (list "id" (attr-text "xml:id" nd))) more (passed-but %mathml-attributes% more))
          (process-children))
        (process-children))))

;; The attributes of the current node among these names, without those
;; given otherwise.
(define (passed-but names given)
  (let loop ((rest names) (out '()))
    (cond ((null? rest) (reverse out))
          ((assoc (car rest) given) (loop (cdr rest) out))
          (else (loop (cdr rest) (cons (list (car rest) (attr-text (car rest))) out))))))

(element mml:math
  (mathml
    (list (list "display"
                (let ((said (attr-text "display")))
                  (cond (said said)
                        ((inside? (current-node) '("equation" "informalequation")) "block")
                        (else #f)))))))

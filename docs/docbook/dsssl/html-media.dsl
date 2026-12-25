;; html-media.dsl -- pictures, films, sounds and mathematics in HTML.
;;
;; Of the objects of a mediaobject the first picture a browser shows is
;; the img of the page. Its file is copied beside the pages, under the
;; path the document names it by, and every other file the pages show
;; with it -- a film, a sound, the picture of an admonition --, so that
;; the directory of the pages holds all a reader needs
;; (%html-copy-media%). A stylesheet cannot read a file: it asks the
;; engine, with a flow object the engine has for it (file-copy), and
;; asks first whether the engine has that -- with one that has not, the
;; files are not touched and a page says where they lie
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

;; Can the engine lay a file beside the pages? The standard's way to
;; ask: an external procedure the engine has not is #f.
(define %flow-class-known%
  (external-procedure "UNREGISTERED::Dazzle//Procedure::flow-object-class?"))

;; Are the files the pages show copied beside them?
(define %copies-media%
  (if (and %html-copy-media% (not %html-media-base%) %flow-class-known%)
      (apply %flow-class-known% (list "UNREGISTERED::Dazzle//Flow Object Class::file-copy"))
      #f))

;; The address of a file as a page says it: as the document says it
;; where that is an address of its own ("https://...", "/fig/a.png", a
;; fragment); else the place of its copy under the pages; else, where
;; nothing is copied, from where the pages lie to where the document
;; names it. Each from the page of the current node: one in the
;; directory of a book says the way up first.
(define (media-address file)
  (cond ((own-address? file) file)
        (%copies-media% (shared-address (media-place file)))
        (else (shared-address (string-append (media-base) file)))))

(define (media-base)
  (cond (%html-media-base% %html-media-base%)
        ((and %html-dir% (not (starts-with? %html-dir% "/")))
         (let loop ((parts (path-parts %html-dir%)) (out ""))
           (if (null? parts) out (loop (cdr parts) (string-append out "../")))))
        (else "")))

;; Where the copy of a file lies under the directory of the pages: under
;; the path the document says, without steps up or on the spot, and in
;; %html-media-dir% where that is one.
(define (media-place file)
  (let ((path (joined (let loop ((parts (path-parts file)) (out '()))
                        (cond ((null? parts) (reverse out))
                              ((member (car parts) '("." "..")) (loop (cdr parts) out))
                              (else (loop (cdr parts) (cons (car parts) out)))))
                      "/")))
    (if %html-media-dir%
        (string-append %html-media-dir% "/" path)
        path)))

;; What a mediaobject shows of its data: its picture; else its film;
;; else its sound. An empty list where it has none of them.
(define (shown-data media)
  (let ((data (picture-of media)))
    (if (node-list-empty? data)
        (let ((video (select-elements (descendants media) "videodata")))
          (if (node-list-empty? video)
              (let ((audio (select-elements (descendants media) "audiodata")))
                (if (node-list-empty? audio) audio (node-list-first audio)))
              (node-list-first video)))
        data)))

;; The file a piece of data names: of a picture with the default
;; extension where it has none (structure.dsl).
(define (data-file data)
  (if (equal? (gi data) "imagedata")
      (picture-file data)
      (attr-text "fileref" data)))

;; The files the pages show, as the document names them, each once:
;; what every mediaobject shows, a picture that stands in none, and the
;; pictures of the admonitions where they have some.
(define (media-files top)
  (let* ((all (descendants top))
         (add (lambda (file out)
                (if (or (not file) (own-address? file) (member file out)) out (cons file out))))
         (shown (let loop ((nl (node-list (select-elements all "mediaobject")
                                          (select-elements all "inlinemediaobject")))
                           (out '()))
                  (if (node-list-empty? nl)
                      out
                      (loop (node-list-rest nl)
                            (let ((data (shown-data (node-list-first nl))))
                              (if (node-list-empty? data) out (add (data-file data) out)))))))
         (bare (let loop ((nl (select-elements all "imagedata")) (out shown))
                 (if (node-list-empty? nl)
                     out
                     (loop (node-list-rest nl)
                           (if (node-list-empty? (media-of (node-list-first nl)))
                               (add (picture-file (node-list-first nl)) out)
                               out))))))
    (reverse
      (if %admon-graphics%
          (let kinds ((names %admonitions%) (out bare))
            (if (null? names)
                out
                (kinds (cdr names)
                       (let ((found (select-elements all (car names))))
                         (if (node-list-empty? found)
                             out
                             (add ($admon-graphic$ (node-list-first found)) out))))))
          bare))))

;; The copies: for each of those files what the engine is asked for --
;; read from where it is started, written under the directory of the
;; pages. A file that is not there is said by the engine, and the pages
;; are written all the same.
(define (media-copies top)
  (if %copies-media%
      (let loop ((files (media-files top)) (out (empty-sosofo)))
        (if (null? files)
            out
            (loop (cdr files)
                  (sosofo-append out
                    (make file-copy source: (car files) system-id: (media-place (car files)))))))
      (empty-sosofo)))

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
        ;; (what the picture is on the page is a procedure a stylesheet
        ;; of one's own may define again: html-param.dsl)
        ($html-picture$ nd
                        (media-address file)
                        (alt-of (media-of nd))
                        (styles (if width (string-append "width: " width) #f)
                                (if depth (string-append "height: " depth) #f)))
        (empty-sosofo))))

(define (played name data)
  (let ((file (attr-text "fileref" data)))
    (if file
        (h name (list (list "controls" "controls") (list "src" (media-address file))))
        (empty-sosofo))))

;; What a mediaobject shows: its picture; else its film or its sound;
;; else the text that stands for them.
(define (media-shown nd)
  (let ((data (shown-data nd)))
    (cond ((node-list-empty? data) (process-node-list (children-in nd '("textobject"))))
          ((equal? (gi data) "imagedata") (process-node-list (object-of data)))
          ((equal? (gi data) "videodata") (played "video" data))
          (else (played "audio" data)))))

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

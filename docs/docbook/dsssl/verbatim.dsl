;; verbatim.dsl -- text that keeps its lines: program listings, screens,
;; synopses, addresses.

;; A display whose lines are the document's: `family` is the font, `mono?`
;; whether every character of it is as wide as every other.
;;
;; The lines of a listing can have NUMBERS, and marks at the lines the
;; areas of a callout name. The stylesheet cannot go through a listing
;; line by line -- its text is the document's, and stays one paragraph --,
;; so the numbers and the marks are columns of their own beside it: a
;; table of one row, the listing in the middle. The engine divides a row
;; that no page holds; one that does not is told by %linenumber-max-lines%
;; to set a longer listing without them.

(define (lines-kept family mono?)
  (let* ((nd (current-node))
         (count (line-count nd))
         (areas (areas-of nd))
         (beside? (or (not %linenumber-max-lines%) (<= count %linenumber-max-lines%)))
         (numbers? (and beside? (numbered? nd)))
         (marks? (and beside? (not (node-list-empty? areas)))))
    (if (or numbers? marks?)
        (shaded nd
          (make table
            space-before: (if %shade-verbatim% %frame-margin% %block-sep%)
            space-after: (if %shade-verbatim% %frame-margin% %block-sep%)
            start-indent: (+ (inherited-start-indent) (if %shade-verbatim% %frame-margin% 0pt))
            end-indent: (+ (inherited-end-indent) (if %shade-verbatim% %frame-margin% 0pt))
            (if numbers?
                (make table-column column-number: 1
                  width: (* (+ %linenumber-length% 1.5) 0.6 (* %bf-size% (verbatim-factor))))
                (empty-sosofo))
            (make table-column column-number: (if numbers? 2 1) width: (table-unit 1))
            (if marks?
                (make table-column column-number: (if numbers? 3 2) width: 3em)
                (empty-sosofo))
            (make table-row
              (if numbers?
                  (bare-cell (with-mode line-numbers (process-node-list nd)))
                  (empty-sosofo))
              (bare-cell (listing-paragraph nd family mono? #f #f #f))
              (if marks?
                  (bare-cell (with-mode line-marks (process-node-list nd)))
                  (empty-sosofo)))))
        (shaded nd
          (listing-paragraph nd family mono? (not %shade-verbatim%) #t %shade-verbatim%)))))

;; A listing with a shade behind it, where one is wanted
;; (%shade-verbatim%): a box, and what is in it -- the listing, or the
;; table of a listing with numbers or marks -- stands in from its edges by
;; its own indents and spaces.
(define (shaded nd content)
  (if %shade-verbatim%
      (make box
        display?: #t
        box-type: 'background
        background-color: (rgb (car %shade-verbatim-color-rgb%)
                               (cadr %shade-verbatim-color-rgb%)
                               (caddr %shade-verbatim-color-rgb%))
        space-before: (if (first-in-item? nd) 0pt %block-sep%)
        space-after: %block-sep%
        keep: (if (short-listing? nd) 'page #f)
        content)
      content))

(define (first-in-item? nd)
  (and (member (gi (parent nd)) %marked-items%)
       (node-list=? nd (first-block (parent nd)))))

(define (bare-cell content)
  (make table-cell
    cell-before-row-margin: 0pt
    cell-after-row-margin: 0pt
    cell-before-column-margin: 0pt
    cell-after-column-margin: 0pt
    start-indent: 0pt
    end-indent: 0pt
    content))

;; The listing itself, one paragraph of the document's text. A line that
;; is longer than the text is wide is broken where it ends
;; (%verbatim-wrap%), with a sign there (%verbatim-wrap-char%) and the
;; rest of it standing in (%verbatim-wrap-indent%) -- not beside numbers
;; or marks: those stand at the lines of the document, and a stylesheet
;; does not know which line was broken. `shaded?`: it stands in a box, in from its
;; edges.
(define (listing-paragraph nd family mono? spaced? wrap? shaded?)
  (let ((in-item? (first-in-item? nd)))
    (make paragraph
      font-family-name: family
      font-size: (listing-size nd mono?)
      line-spacing: (leading (listing-size nd mono?))
      font-weight: 'medium
      font-posture: 'upright
      lines: (if (and wrap? %verbatim-wrap%) 'asis-wrap 'asis)
      ;; where a line is broken: a sign at its end, and what is left of it
      ;; stands in -- a line that ends where the document ends it has
      ;; neither
      asis-wrap-char: (if (and wrap? %verbatim-wrap%) %verbatim-wrap-char% #f)
      asis-wrap-indent: (if (and wrap? %verbatim-wrap% %verbatim-wrap-indent%)
                            (* %verbatim-wrap-indent% (if mono? 0.6 0.5) (listing-size nd mono?))
                            0pt)
      input-whitespace-treatment: 'preserve
      quadding: 'start
      hyphenate?: #f
      keep: (if (short-listing? nd) 'page #f)
      orphan-count: (listing-lines-together)
      widow-count: (listing-lines-together)
      start-indent: (+ (inherited-start-indent)
                       (if shaded? %frame-margin% 0pt)
                       (* (string-length (lines-indent nd)) (if mono? 0.6 0.5) (listing-size nd mono?)))
      end-indent: (+ (inherited-end-indent) (if shaded? %frame-margin% 0pt))
      space-before: (cond (shaded? %frame-margin%)
                          ((or in-item? (not spaced?)) 0pt)
                          (else %block-sep%))
      space-after: (cond (shaded? %frame-margin%)
                         (spaced? %block-sep%)
                         (else 0pt))
      (process-children))))

;; The factor a listing is smaller by than the text around it.
(define (verbatim-factor)
  (if %verbatim-size-factor% %verbatim-size-factor% 1))

;; The size of a listing's text. Where the listing says how many
;; characters its lines have room for (width), or no factor is given,
;; the size at which so many fit -- but no larger than it is otherwise.
(define (listing-size nd mono?)
  (let ((usual (* (inherited-font-size) (if mono? (verbatim-factor) 1)))
        (columns (number-of (attr "width" nd) #f)))
    (if (and mono? (or (and columns (> columns 0)) (not %verbatim-size-factor%)))
        (let ((fitting (/ (- %text-width% (inherited-start-indent))
                          (* 0.6 (if (and columns (> columns 0)) columns %verbatim-default-width%)))))
          (if (< fitting usual) fitting usual))
        usual)))

;; What the lines of this display are moved in by: a string, "" for none.
(define (lines-indent nd)
  (let ((by (case (gi nd)
              (("programlisting") %indent-programlisting-lines%)
              (("screen") %indent-screen-lines%)
              (("synopsis") %indent-synopsis-lines%)
              (("funcsynopsisinfo") %indent-funcsynopsisinfo-lines%)
              (("literallayout") %indent-literallayout-lines%)
              (("address") %indent-address-lines%)
              (else #f))))
    (if (string? by) by "")))

;; Has this listing no more lines than are kept on one page
;; (%verbatim-keep-lines%)?
;; How many lines of a listing that is divided stay together at the foot
;; of a page and at the head of the next.
(define (listing-lines-together)
  (if %verbatim-min-lines% %verbatim-min-lines% 1))

(define (short-listing? nd)
  (and %verbatim-keep-lines%
       (<= (line-count nd) %verbatim-keep-lines%)))

;; ---------------------------------------------------------- line numbers

;; The column of the numbers: a line for each line of the listing, the
;; number in the first and in every %linenumber-mod%th. (Lines the
;; stylesheet writes: made in a mode, see lib.dsl.)
(mode line-numbers
  (default
    (let* ((nd (current-node))
           (first (number-of (attr "startinglinenumber" nd) 1))
           (count (line-count nd)))
      (make paragraph
        font-family-name: %mono-font-family%
        font-size: (listing-size nd #t)
        line-spacing: (leading (listing-size nd #t))
        font-weight: 'medium
        font-posture: 'upright
        lines: 'asis
        input-whitespace-treatment: 'preserve
        quadding: 'start
        start-indent: 0pt
        (let loop ((i 0) (out (empty-sosofo)))
          (if (= i count)
              out
              (loop (+ i 1)
                    (sosofo-append out
                      (if (or (= i 0)
                              (= %linenumber-mod% 0)
                              (= (remainder (+ first i) %linenumber-mod%) 0))
                          (sosofo-append (literal (padded-number (+ first i))) ($linenumber-space$))
                          (literal "\U-00A0;"))
                      (literal "\U-000A;")))))))))

;; ---------------------------------------------------------- callout areas

(define (callout-look content)
  (make sequence
    font-family-name: %title-font-family%
    font-weight: 'bold
    font-posture: 'upright
    content))

;; The column of the marks: a line for each line of the listing, and in
;; the line an area names its mark.
(mode line-marks
  (default
    (let* ((nd (current-node))
           (areas (areas-of nd))
           (first (number-of (attr "startinglinenumber" nd) 1))
           (count (line-count nd)))
      (make paragraph
        font-family-name: %mono-font-family%
        font-size: (listing-size nd #t)
        line-spacing: (leading (listing-size nd #t))
        lines: 'asis
        input-whitespace-treatment: 'preserve
        quadding: 'start
        start-indent: 0.5em
        (let loop ((i 0) (out (empty-sosofo)))
          (if (= i count)
              out
              (loop (+ i 1)
                    (sosofo-append out
                      (let marks ((rest areas) (here (empty-sosofo)) (any? #f))
                        (cond ((node-list-empty? rest)
                               (if any? here (literal "\U-00A0;")))
                              ((= (area-line (node-list-first rest)) (+ first i))
                               (marks (node-list-rest rest)
                                      (sosofo-append here
                                        (make link
                                          destination: (node-list-address (node-list-first rest))
                                          (callout-look (literal (callout-bug (area-number (node-list-first rest)))))))
                                      #t))
                              (else (marks (node-list-rest rest) here any?))))
                      (literal "\U-000A;")))))))))

(element programlisting (lines-kept %mono-font-family% #t))
(element screen (lines-kept %mono-font-family% #t))
(element synopsis (lines-kept %mono-font-family% #t))
(element classsynopsisinfo (lines-kept %mono-font-family% #t))
(element funcsynopsisinfo (lines-kept %mono-font-family% #t))
(element synopsisinfo (lines-kept %mono-font-family% #t))

(define (mono-size)
  (* (inherited-font-size) (verbatim-factor)))

(element literallayout
  (if (equal? (attr "class") "monospaced")
      (lines-kept %mono-font-family% #t)
      (lines-kept %body-font-family% #f)))

;; An address is lines in a column of a title page or of the text, and a
;; piece of a line inside an author's.
(element address
  (if (set-in-line? (current-node))
      (make sequence (process-children))
      (lines-kept %body-font-family% #f)))

;; A listing with marks beside its lines, and the list that explains them.
(element programlistingco (informal))
(element screenco (informal))
;; The areas are marked in a column beside the listing; where they are
;; declared they are nothing.
(element areaspec (empty-sosofo))
(element areaset (empty-sosofo))
(element area (empty-sosofo))

;; A mark in a listing, and one that points back at it.
(element co
  (callout-look (literal (callout-bug (element-number (current-node))))))

(element coref
  (let ((to (target-of (attr "linkend"))))
    (callout-look
      (literal (if (node-list-empty? to)
                   (gentext "xref-missing")
                   (callout-bug (if (equal? (gi to) "co") (element-number to) (area-number to))))))))

;; The marks a callout explains: those of the areas and marks it names
;; (arearefs), each a link to it; "" where it names none.
(define (callout-marks item)
  (let loop ((ids (split-names (attr "arearefs" item))) (out (empty-sosofo)))
    (if (null? ids)
        out
        (loop (cdr ids)
              (let ((to (target-of (car ids))))
                (sosofo-append out
                  (if (node-list-empty? to)
                      (literal (gentext "xref-missing"))
                      (make link
                        destination: (node-list-address to)
                        (callout-look
                          (literal (callout-bug (if (equal? (gi to) "co") (element-number to) (area-number to)))))))))))))

;; A line break an author asks for, in a synopsis and in a production.
(element sbr (make paragraph-break))

;; A remark of the author's on a line of a listing: in the text face.
(element lineannotation
  (make sequence
    font-family-name: %body-font-family%
    font-posture: 'italic
    (process-children)))

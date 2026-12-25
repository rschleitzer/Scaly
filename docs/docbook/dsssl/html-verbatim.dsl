;; html-verbatim.dsl -- text that keeps its lines, in HTML: program
;; listings, screens, synopses, addresses; the numbers of their lines and
;; the marks of callouts.
;;
;; A listing is a pre, and the lines in it are the document's: a line
;; end the document has behind the start tag is the listing's first,
;; empty line. (HTML drops one line end right behind the start of a pre:
;; the stylesheet writes one there, so what follows is the document's.)
;; A line longer than the page is wide is not broken: the listing scrolls
;; in its own box, which is the style sheet's doing. The words of a
;; listing that says its language are in colours (html-code.dsl).
;;
;; Numbers and marks stand in columns of their own beside the listing,
;; as on the printed page: a pre of numbers before it, a pre of marks
;; behind it, a line for each line of the listing.

(define (kept-lines code? classes)
  (let* ((nd (current-node))
         (areas (areas-of nd))
         (numbers? (numbered? nd))
         (marks? (not (node-list-empty? areas)))
         (language (attr-text "language" nd))
         (colours (if code? (code-language nd) #f))
         (text (h "pre" (own-attributes nd classes)
                 (line-end)
                 (if code?
                     (h "code" (list (list "class" (if language (string-append "language-" language) #f)))
                       (if colours
                           (code-children nd colours)
                           (process-children)))
                     (process-children)))))
    (if (or numbers? marks?)
        (hb "div" (list (list "class" (string-append "listing"
                                                     (if numbers? " numbered" "")
                                                     (if marks? " marked" ""))))
          (if numbers? (line-numbers nd) (empty-sosofo))
          text
          (if marks? (line-marks nd areas) (empty-sosofo)))
        (sosofo-append text (line-end)))))

;; The column of the numbers: the number in the first line and in every
;; %linenumber-mod%th. Nobody reads it aloud, and it is not copied with
;; the listing.
(define (line-numbers nd)
  (let ((first (number-of (attr "startinglinenumber" nd) 1))
        (count (line-count nd)))
    (h "pre" '(("class" "line-numbers") ("aria-hidden" "true"))
      (line-end)
      (let loop ((i 0) (out (empty-sosofo)))
        (if (= i count)
            out
            (loop (+ i 1)
                  (sosofo-append out
                    (if (or (= i 0)
                            (= %linenumber-mod% 0)
                            (= (remainder (+ first i) %linenumber-mod%) 0))
                        (sosofo-append (literal (padded-number (+ first i))) ($linenumber-space$))
                        (empty-sosofo))
                    (line-end))))))))

;; The column of the marks: in the line an area names its mark, which
;; leads to the callout that explains it; the callout leads back here.
(define (line-marks nd areas)
  (let ((first (number-of (attr "startinglinenumber" nd) 1))
        (count (line-count nd)))
    (h "pre" '(("class" "line-marks"))
      (line-end)
      (let loop ((i 0) (out (empty-sosofo)))
        (if (= i count)
            out
            (loop (+ i 1)
                  (sosofo-append out
                    (let marks ((rest areas) (here (empty-sosofo)))
                      (cond ((node-list-empty? rest) here)
                            ((= (area-line (node-list-first rest)) (+ first i))
                             (marks (node-list-rest rest)
                                    (sosofo-append here (area-mark (node-list-first rest)))))
                            (else (marks (node-list-rest rest) here))))
                    (line-end))))))))

(define (area-mark area)
  (let ((callout (callout-of area))
        (bug (literal (callout-bug (area-number area)))))
    (if (node-list-empty? callout)
        (h "b" (list (list "class" "co") (list "id" (attr-text "xml:id" area))) bug)
        (h "a" (list (list "class" "co")
                     (list "id" (attr-text "xml:id" area))
                     (list "href" (address-of callout)))
          bug))))

;; The callout that explains an area or a mark: the one it names
;; (linkends), else the one of the list beside its listing that names it.
(define (callout-of nd)
  (let ((said (split-names (attr "linkends" nd))))
    (if (null? said)
        (let ((id (attr-text "xml:id" nd))
              (set-id (if (equal? (gi (parent nd)) "areaset") (attr-text "xml:id" (parent nd)) #f))
              (home (ancestor-named nd '("programlistingco" "screenco" "imageobjectco"))))
          (if (or (not (or id set-id)) (node-list-empty? home))
              (empty-node-list)
              (let loop ((nl (select-elements (descendants home) "callout")))
                (cond ((node-list-empty? nl) (empty-node-list))
                      ((let ((refs (split-names (attr "arearefs" (node-list-first nl)))))
                         (or (and id (member id refs)) (and set-id (member set-id refs))))
                       (node-list-first nl))
                      (else (loop (node-list-rest nl)))))))
        (target-of (car said)))))

(element programlisting (kept-lines #t #f))
(element screen (kept-lines #f #f))
(element synopsis (kept-lines #f #f))
(element classsynopsisinfo (kept-lines #t #f))
(element funcsynopsisinfo (kept-lines #t #f))
(element synopsisinfo (kept-lines #t #f))

(element literallayout
  (kept-lines #f (if (equal? (attr "class") "monospaced") "monospaced" #f)))

;; An address is lines of its own between blocks, and a piece of a line
;; inside an author's.
(element address
  (if (set-in-line? (current-node))
      (el "span" (process-children))
      (elb "address" (process-children))))

;; The areas are marked in a column beside the listing; where they are
;; declared they are nothing.
(element areaspec (empty-sosofo))
(element areaset (empty-sosofo))
(element area (empty-sosofo))

;; A mark in a listing: it leads to the callout that explains it, where
;; it names one.
(element co
  (let* ((nd (current-node))
         (callout (callout-of nd))
         (bug (literal (callout-bug (element-number nd)))))
    (if (node-list-empty? callout)
        (el "b" bug)
        (el-with "a" (list (list "href" (address-of callout))) bug))))

;; The mark of an area or of a mark in a listing, as a link to it.
(define (mark-of id)
  (let ((to (target-of id)))
    (if (node-list-empty? to)
        (h "b" '(("class" "co")) (literal (gentext "xref-missing")))
        (h "a" (list (list "class" "co") (list "href" (address-of to)))
          (literal (callout-bug (if (equal? (gi to) "co") (element-number to) (area-number to))))))))

(element coref
  (mark-of (attr "linkend")))

;; A list of callouts is a dl: of each the marks it explains -- those of
;; the areas and marks it names, each a link there -- and what it says.
(element calloutlist (list-of "dl" '("callout") '()))

(element callout
  (let* ((nd (current-node))
         (ids (split-names (attr "arearefs" nd))))
    (elb "div"
      (h "dt" '()
        (if (null? ids)
            (h "b" '(("class" "co")) (literal "(" (number->string (child-number nd)) ")"))
            (let loop ((rest ids) (out (empty-sosofo)))
              (if (null? rest)
                  out
                  (loop (cdr rest) (sosofo-append out (mark-of (car rest)) (literal " ")))))))
      (h "dd" '() (process-children)))))

;; A line break an author asks for, in a synopsis and in a production.
(element sbr (void "br" '()))

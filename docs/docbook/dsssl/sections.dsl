;; sections.dsl -- titles and headings, sections.
;;
;; A title is set by its own rule, where it stands: the rule looks at what
;; the title is the title of and makes the heading of a chapter, of a
;; section, of a figure. The number before it is the stylesheet's, the text
;; is the document's -- and a title that is still empty has its paragraph
;; and its place on the page all the same.

;; ------------------------------------------------------------------ styles

(define heading-style
  (style
    font-family-name: %title-font-family%
    font-weight: 'bold
    font-posture: 'upright
    quadding: 'start
    hyphenate?: #f))

;; The heading of a component -- a chapter's, and that of the contents.
(define (component-heading content)
  (make paragraph
    use: heading-style
    font-size: (HSIZE 5)
    line-spacing: (leading (HSIZE 5))
    quadding: %component-title-quadding%
    start-indent: 0pt
    space-before: (* (HSIZE 5) %head-before-factor%)
    space-after: (* (HSIZE 5) %head-after-factor% 2)
    keep-with-next?: #t
    heading-level: (if %generate-heading-level% 1 0)
    content))

;; The size of the heading of a section by its level.
(define (section-size level)
  (HSIZE (- 4 (if (> level 5) 5 level))))

;; ------------------------------------------------------------------ titles

(element title (title (titled-by (current-node))))

(define (title owner)
  (let ((g (gi owner)))
    (cond ((member g '("set" "book")) (book-title owner))
          ((member g '("part" "reference")) (part-title owner))
          ((equal? g "article") (article-title owner))
          ((member g %components%) (component-title owner))
          ((member g %sections%) (section-title owner))
          ((member g '("figure" "table" "example" "equation" "procedure" "task")) (formal-title owner))
          ((member g %admonitions%) (admonition-title owner))
          ((equal? g "formalpara") (formalpara-title owner))
          (else (block-title owner)))))

(define (book-title owner)
  (make paragraph
    use: heading-style
    keep-with-next?: #t
    font-size: (HSIZE 7)
    line-spacing: (leading (HSIZE 7))
    quadding: %division-title-quadding%
    start-indent: 0pt
    space-before: (* 0.18 %page-height%)
    space-after: (* 2 %block-sep%)
    heading-level: (if %generate-heading-level% 1 0)
    (process-children)))

(define (part-title owner)
  (make paragraph
    use: heading-style
    keep-with-next?: #t
    font-size: (HSIZE 6)
    line-spacing: (leading (HSIZE 6))
    quadding: %division-title-quadding%
    start-indent: 0pt
    space-before: (if (own-pages? owner) (* 0.18 %page-height%) (* 2 %block-sep%))
    space-after: (* 2 %block-sep%)
    heading-level: (if %generate-heading-level% 1 0)
    (literal (heading-prefix owner))
    (process-children)))

(define (article-title owner)
  (make paragraph
    use: heading-style
    keep-with-next?: #t
    font-size: (HSIZE 6)
    line-spacing: (leading (HSIZE 6))
    quadding: %article-title-quadding%
    start-indent: 0pt
    space-after: %block-sep%
    heading-level: (if %generate-heading-level% 1 0)
    (process-children)))

(define (component-title owner)
  (component-heading
    (sosofo-append
      (literal (heading-prefix owner))
      (process-children))))

(define (section-title owner)
  (let* ((level (section-level owner))
         (size (section-size level)))
    (make paragraph
      use: heading-style
      keep-with-next?: #t
      font-size: size
      line-spacing: (leading size)
      font-posture: (if (> level 4) 'italic 'upright)
      quadding: %section-title-quadding%
      start-indent: (if (< level 3) 0pt %body-start-indent%)
      space-before: (* size %head-before-factor% 1.4)
      space-after: (* size %head-after-factor%)
      heading-level: (if %generate-heading-level% (+ level 1) 0)
      (literal (heading-prefix owner))
      (process-children))))

;; The title of anything else that may have one -- a list, a sidebar, an
;; abstract, a set of questions: a bold line over it.
(define (block-title owner)
  (make paragraph
    use: heading-style
    keep-with-next?: #t
    font-size: %bf-size%
    line-spacing: (leading %bf-size%)
    space-before: %para-sep%
    space-after: (/ %para-sep% 2)
    (process-children)))

;; Under a title, smaller.
(element subtitle
  (let* ((owner (titled-by (current-node)))
         (g (gi owner))
         (big? (member g '("set" "book" "part" "reference" "article")))
         (size (cond (big? (HSIZE 4))
                     ((member g %components%) (HSIZE 3))
                     (else (HSIZE 1)))))
    (make paragraph
      use: heading-style
      keep-with-next?: #t
      font-weight: 'medium
      font-size: size
      line-spacing: (leading size)
      quadding: (cond ((equal? g "article") %article-subtitle-quadding%)
                      (big? %division-subtitle-quadding%)
                      ((member g %components%) %component-subtitle-quadding%)
                      (else %section-subtitle-quadding%))
      start-indent: 0pt
      space-after: (* size %head-after-factor%)
      (process-children))))

;; A short title stands in the running head and nowhere in the text.
(element titleabbrev (empty-sosofo))

;; ---------------------------------------------------------------- sections

(element section (section))
(element sect1 (section))
(element sect2 (section))
(element sect3 (section))
(element sect4 (section))
(element sect5 (section))
(element simplesect (section))
(element refsection (section))
(element refsect1 (section))
(element refsect2 (section))
(element refsect3 (section))
(element refsynopsisdiv (section))
(element glossdiv (section))
(element bibliodiv (section))
(element indexdiv (section))
(element qandadiv (section))
(element taskprerequisites (section))
(element taskrelated (section))
(element tasksummary (section))

(define (section)
  (in-language
    (make display-group
      (process-children))))

;; A heading that is no section's: as large as its renderas says, or as
;; that of a section beside it.
(element bridgehead
  (let* ((as (attr "renderas"))
         (level (cond ((equal? as "sect1") 1)
                      ((equal? as "sect2") 2)
                      ((equal? as "sect3") 3)
                      ((equal? as "sect4") 4)
                      ((equal? as "sect5") 5)
                      (else (+ 1 (depth-in (current-node) %sections%)))))
         (size (section-size level)))
    (make paragraph
      use: heading-style
      keep-with-next?: #t
      font-size: size
      line-spacing: (leading size)
      space-before: (* size %head-before-factor% 1.4)
      space-after: (* size %head-after-factor%)
      (process-children))))

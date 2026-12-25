;; synopses.dsl -- how a command, a function, a class is called; grammars.

;; -------------------------------------------------------------- commands

;; One paragraph, the command's name bold, its arguments in the brackets
;; their choice asks for.
(element cmdsynopsis
  (make paragraph
    font-family-name: %mono-font-family%
    font-size: (mono-size)
    quadding: 'start
    space-before: %block-sep%
    space-after: %block-sep%
    start-indent: (+ (inherited-start-indent) 2em)
    first-line-start-indent: -2em
    (process-children)))

(element (cmdsynopsis command)
  (make sequence
    font-weight: 'bold
    (literal (if (node-list-empty? (previous-element (current-node))) "" " "))
    (process-children)))

(element arg
  (let ((nd (current-node)))
    (make sequence
      (literal (if (equal? (gi (parent nd)) "group")
                   (if (node-list-empty? (previous-element nd)) "" " | ")
                   " "))
      (literal (if (equal? (gi (parent nd)) "group") "" (choice-open nd)))
      (process-children)
      (literal (if (equal? (gi (parent nd)) "group") "" (choice-close nd))))))

(element group
  (let ((nd (current-node)))
    (make sequence
      (literal (if (equal? (gi (parent nd)) "group")
                   (if (node-list-empty? (previous-element nd)) "" " | ")
                   " "))
      (literal (choice-open nd))
      (process-children)
      (literal (choice-close nd)))))

(element synopfragment
  (make paragraph
    font-family-name: %mono-font-family%
    font-size: (mono-size)
    (literal "(" (number->string (child-number (current-node))) ") ")
    (process-children)))

(element synopfragmentref
  (let ((to (target-of (attr "linkend"))))
    (make sequence
      (literal " (" (if (node-list-empty? to)
                        (gentext "xref-missing")
                        (number->string (child-number to)))
               ") ")
      (process-children))))

;; ------------------------------------------------------------- functions

(element funcsynopsis
  (make display-group
    space-before: %block-sep%
    space-after: %block-sep%
    (process-children)))

(element funcprototype
  (if (kr?)
      (make display-group
        font-family-name: %mono-font-family%
        font-size: (mono-size)
        (process-node-list (children-in (current-node) '("funcdef" "paramdef"))))
      (make paragraph
        font-family-name: %mono-font-family%
        font-size: (mono-size)
        quadding: 'start
        start-indent: (+ (inherited-start-indent) 2em)
        first-line-start-indent: -2em
        (process-node-list (children-in (current-node) '("modifier" "funcdef")))
        (literal "(")
        (process-node-list (children-in (current-node) '("void" "varargs" "paramdef")))
        (literal ");"))))

;; In the style of K and R the line of the function: what stands before
;; it, its name, and between the parentheses the names of its parameters,
;; shown again.
(element funcdef
  (if (kr?)
      (let ((prototype (parent (current-node))))
        (make paragraph
          quadding: 'start
          (with-mode #f (process-node-list (children-in prototype '("modifier"))))
          (process-children)
          (literal "(")
          (let loop ((nl (children-in prototype '("void" "varargs" "paramdef"))) (first? #t) (out (empty-sosofo)))
            (if (node-list-empty? nl)
                out
                (loop (node-list-rest nl)
                      #f
                      (sosofo-append out
                        (literal (if first? "" ", "))
                        (let ((nd (node-list-first nl)))
                          (cond ((equal? (gi nd) "void") (literal "void"))
                                ((equal? (gi nd) "varargs") (literal "..."))
                                (else (with-mode again
                                        (process-node-list (children (first-child nd "parameter")))))))))))
          (literal ")")))
      (make sequence (process-children))))

(element (funcdef function)
  (make sequence
    font-weight: (if %funcsynopsis-decoration% 'bold (inherited-font-weight))
    (process-children)))
(element void (literal "void"))
(element varargs (literal "..."))

(element paramdef
  (if (kr?)
      (make paragraph
        quadding: 'start
        start-indent: (+ (inherited-start-indent) %kr-funcsynopsis-indent%)
        (process-children)
        (literal ";"))
      (make sequence
        (process-children)
        (literal (if (node-list-empty? (next-element (current-node))) "" ", ")))))

(element (paramdef parameter)
  (make sequence
    font-posture: (if %funcsynopsis-decoration% 'italic (inherited-font-posture))
    (process-children)))
(element funcparams (make sequence (literal "(") (process-children) (literal ")")))

;; ---------------------------------------------- classes, fields, methods

;; What is one line of a synopsis: its parts with a space between them.
(define (synopsis-line)
  (let ((content (spaced-children " ")))
    (if (set-in-line? (current-node))
        (make sequence content)
        (make paragraph
          font-family-name: %mono-font-family%
          font-size: (mono-size)
          quadding: 'start
          start-indent: (+ (inherited-start-indent) 2em)
          first-line-start-indent: -2em
          content))))

(element fieldsynopsis (synopsis-line))
(element methodsynopsis (synopsis-line))
(element constructorsynopsis (synopsis-line))
(element destructorsynopsis (synopsis-line))
(element typedefsynopsis (synopsis-line))
(element macroprototype (synopsis-line))
(element enumitem (synopsis-line))
(element ooclass (make sequence (spaced-children " ")))
(element ooexception (make sequence (spaced-children " ")))
(element oointerface (make sequence (spaced-children " ")))
(element methodparam
  (make sequence
    (literal (if (equal? (gi (previous-element (current-node))) "methodparam") ", " "("))
    (spaced-children " ")
    (literal (if (equal? (gi (next-element (current-node))) "methodparam") "" ")"))))
(element macrodef (make sequence (spaced-children " ")))

(define (synopsis-group)
  (make display-group
    space-before: %block-sep%
    space-after: %block-sep%
    (process-children)))

(element classsynopsis (synopsis-group))
(element enumsynopsis (synopsis-group))
(element macrosynopsis (synopsis-group))
(element unionsynopsis (synopsis-group))
(element packagesynopsis (synopsis-group))

;; ---------------------------------------------------------------- grammars

(element productionset (informal))

;; A production: what is defined, "::=", and what it is.
(element production
  (make paragraph
    space-before: (/ %para-sep% 2)
    space-after: (/ %para-sep% 2)
    quadding: 'start
    start-indent: (+ (inherited-start-indent) 2em)
    first-line-start-indent: -2em
    (literal "[" (label-of (current-node)) "] ")
    (process-children)))

(element lhs
  (make sequence
    font-family-name: %mono-font-family%
    font-size: (* (inherited-font-size) (verbatim-factor))
    font-posture: 'italic
    (process-children)))

(element rhs
  (make sequence
    font-family-name: %mono-font-family%
    font-size: (* (inherited-font-size) (verbatim-factor))
    (literal " ::= ")
    (process-children)))

(element (rhs nonterminal)
  (linked
    (make sequence
      font-posture: 'italic
      (process-children))))

(element constraint
  (let ((to (target-of (attr "linkend"))))
    (make sequence
      (literal " [ ")
      (if (node-list-empty? to)
          (literal (gentext "xref-missing"))
          (link-to-node to (title-again to)))
      (literal " ]"))))

(element productionrecap
  (let ((to (target-of (attr "linkend"))))
    (if (and (not (node-list-empty? to)) (equal? (gi to) "production"))
        (make paragraph
          quadding: 'start
          start-indent: (+ (inherited-start-indent) 2em)
          first-line-start-indent: -2em
          (with-mode recap (process-node-list to)))
        (make paragraph (literal (gentext "xref-missing"))))))

(mode recap
  (element production (process-children)))

;; ------------------------------------------------------------ more of them

;; A template and what it is specialised for, in the typewriter face.
(element template (mono))
(element specializedtemplate (mono))

;; A union: its types, a bar between them.
(element union (make sequence (spaced-children " | ")))

;; What an item of an enumeration means.
(element enumitemdescription (plain))

;; What a constraint of a grammar says: a block of its own.
(element constraintdef
  (make display-group
    space-before: %para-sep%
    space-after: %para-sep%
    start-indent: (+ (inherited-start-indent) 2em)
    (process-children)))

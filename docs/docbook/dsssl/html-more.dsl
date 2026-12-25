;; html-more.dsl -- synopses, the messages of a program, bibliographies,
;; an index written out, reference pages, in HTML; and the rule for every
;; element none was written for.

;; ---------------------------------------------------------------- synopses

;; The synopsis of a command: one line that may be broken, the command,
;; its arguments in the brackets their choice asks for.
(element cmdsynopsis
  (let ((nd (current-node)))
    (if (node-list-empty? (children-in nd '("synopfragment")))
        (elb "p" (process-children))
        (elb "div"
          (hb "p" '() (process-node-list (children-except nd '("synopfragment"))))
          (process-node-list (children-in nd '("synopfragment")))))))

(element (cmdsynopsis command)
  (sosofo-append
    (literal (if (node-list-empty? (previous-element (current-node))) "" " "))
    (el "b" (process-children))))

(element arg
  (let* ((nd (current-node))
         (grouped? (equal? (gi (parent nd)) "group")))
    (el "span"
      (literal (if grouped?
                   (if (node-list-empty? (previous-element nd)) "" " | ")
                   " "))
      (literal (if grouped? "" (choice-open nd)))
      (process-children)
      (literal (if grouped? "" (choice-close nd))))))

(element group
  (let ((nd (current-node)))
    (el "span"
      (literal (if (equal? (gi (parent nd)) "group")
                   (if (node-list-empty? (previous-element nd)) "" " | ")
                   " "))
      (literal (choice-open nd))
      (process-children)
      (literal (choice-close nd)))))

(element synopfragment
  (elb "p"
    (literal "(" (number->string (child-number (current-node))) ") ")
    (process-children)))

(element synopfragmentref
  (let ((to (target-of (attr "linkend"))))
    (el "span"
      (literal " (")
      (if (node-list-empty? to)
          (literal (gentext "xref-missing"))
          (link-to-node to (literal (number->string (child-number to)))))
      (literal ") ")
      (process-children))))

;; The synopsis of a function, as C writes it (%funcsynopsis-style%).
(element funcsynopsis (elb "div" (line-end) (process-children)))

(element funcprototype
  (let ((nd (current-node)))
    (if (kr?)
        (elb "div"
          (line-end)
          (process-node-list (children-in nd '("funcdef" "paramdef"))))
        (elb "p"
          (process-node-list (children-in nd '("modifier" "funcdef")))
          (literal "(")
          (process-node-list (children-in nd '("void" "varargs" "paramdef")))
          (literal ");")))))

(element funcdef
  (if (kr?)
      (let ((prototype (parent (current-node))))
        (elb "p"
          (process-node-list (children-in prototype '("modifier")))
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
      (el "span" (process-children))))

(element (funcdef function)
  (el (if %funcsynopsis-decoration% "b" "span") (process-children)))

(element void (el "span" (literal "void")))
(element varargs (el "span" (literal "...")))

(element paramdef
  (if (kr?)
      (elb "p" (process-children) (literal ";"))
      (el "span"
        (process-children)
        (literal (if (node-list-empty? (next-element (current-node))) "" ", ")))))

(element (paramdef parameter)
  (el (if %funcsynopsis-decoration% "var" "span") (process-children)))

;; The line of a field, a method, a type: its parts with a space between
;; them.
(define (synopsis-line)
  (cond ((set-in-line? (current-node)) (el "span" (spaced-children " ")))
        ((text-only? (current-node)) (elb "p" (spaced-children " ")))
        (else (elb "div" (spaced-children " ")))))

(element fieldsynopsis (synopsis-line))
(element methodsynopsis (synopsis-line))
(element constructorsynopsis (synopsis-line))
(element destructorsynopsis (synopsis-line))
(element typedefsynopsis (synopsis-line))
(element macroprototype (synopsis-line))
(element enumitem (synopsis-line))
(element ooclass (el "span" (spaced-children " ")))
(element ooexception (el "span" (spaced-children " ")))
(element oointerface (el "span" (spaced-children " ")))
(element macrodef (el "span" (spaced-children " ")))
(element union (el "span" (spaced-children " | ")))

(element methodparam
  (el "span"
    (literal (if (equal? (gi (previous-element (current-node))) "methodparam") ", " "("))
    (spaced-children " ")
    (literal (if (equal? (gi (next-element (current-node))) "methodparam") "" ")"))))

;; A production of a grammar: its number, what is defined, how.
(element production
  (elb "p"
    (h "span" '(("class" "label")) (literal "[" (label-of (current-node)) "] "))
    (process-children)))

(element rhs
  (el "code" (literal " ::= ") (process-children)))

(element constraint
  (let ((to (target-of (attr "linkend"))))
    (el "span"
      (literal " [ ")
      (if (node-list-empty? to)
          (literal (gentext "xref-missing"))
          (link-to-node to (title-again to)))
      (literal " ]"))))

(element productionrecap
  (let ((to (target-of (attr "linkend"))))
    (if (and (not (node-list-empty? to)) (equal? (gi to) "production"))
        (elb "p" (with-mode recap (process-node-list to)))
        (elb "p" (literal (gentext "xref-missing"))))))

(mode recap
  (element production (process-children))
  (element lhs (again (process-children)))
  (element rhs (again (sosofo-append (literal " ::= ") (process-children)))))

;; ---------------------------------------------------------------- messages

;; A fact about a message: the word for it, and what the document says.
(define (message-fact)
  (elb "p"
    (h "b" '() (literal (element-word (current-node)) ": "))
    (process-children)))

(element msglevel (message-fact))
(element msgorig (message-fact))
(element msgaud (message-fact))

;; ----------------------------------------------------------- bibliographies

;; An entry of a bibliography: its number where entries have numbers
;; (biblio-number), its parts with a comma between them. One the document
;; does not refer to is left out where that is wanted
;; (biblio-filter-used).
(element biblioentry
  (if (entry-wanted? (current-node))
      (elb "p"
        (literal (entry-number-prefix (current-node)))
        (spaced-children ", ")
        (literal "."))
      (empty-sosofo)))

(element bibliomixed
  (if (entry-wanted? (current-node))
      (elb "p"
        (literal (entry-number-prefix (current-node)))
        (process-children))
      (empty-sosofo)))

(element biblioset (el "span" (spaced-children ", ")))
(element (biblioentry title) (el "cite" (process-children)))
(element (biblioset title) (el "cite" (process-children)))
(element (bibliomixed title) (el "cite" (process-children)))
(element (bibliomset title) (el "cite" (process-children)))
(element (biblioentry abbrev) (el "span" (bracketed "[" "]")))
(element (bibliomixed abbrev) (el "span" (bracketed "[" "]")))

;; ----------------------------------------------------- an index written out

(define (index-reference word)
  (elb "p"
    (h "i" '() (literal (gentext word) " "))
    (linked (process-children))))

(element seeie (index-reference "see"))
(element seealsoie (index-reference "seealso"))

;; -------------------------------------------------------- reference pages

(element refmeta (empty-sosofo))
(element refmiscinfo (empty-sosofo))

;; "name, another -- what it is for", under the heading "Name" where one
;; is wanted (%refentry-generate-name%).
(element refnamediv
  (let ((nd (current-node)))
    (elb "section"
      (line-end)
      (if (and %refentry-generate-name% (node-list-empty? (title-of nd)))
          (hb (heading-name nd) '(("class" "title")) (literal (gentext "refnamediv" nd)))
          (empty-sosofo))
      (process-node-list (children-in nd '("title")))
      (hb "p" '()
        (process-node-list (children-except nd '("title" "titleabbrev" "info")))))))

(element refname
  (sosofo-append
    (literal (if (equal? (gi (previous-element (current-node))) "refname") ", " ""))
    (el "code" (process-children))))

(element refpurpose
  (el "span" (literal " \U-2014; ") (process-children)))

(element refdescriptor
  (el "span" (process-children) (literal ": ")))

(element refclass
  (el "span" (literal " (") (process-children) (literal ")")))

;; ------------------------------------------------------------ every other

;; An element no rule was written for is what the document type says of
;; it: nothing but its place where it is declared empty; a piece of the
;; line where it stands in one; a paragraph where it takes text; else a
;; group of what it holds. Each with the element's name as its class.
(default
  (let* ((nd (current-node))
         (g (gi nd)))
    (cond ((starts-with? g "mml:") (mathml))
          ((member g %empty-elements%) (place-only))
          ((or (member g %html-line-always%) (set-in-line? nd))
           (in-line (process-children)))
          ((member g %text-elements%)
           (if (text-only? nd)
               (elb "p" (process-children))
               (elb "div" (process-children))))
          (else (elb "div" (line-end) (process-children))))))

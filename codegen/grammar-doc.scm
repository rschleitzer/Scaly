<![CDATA[; grammar-doc.scm - Generate DocBook productionset from grammar

; The index terms of the grammar stand before the productions, each with the
; productions it leads to (zone): a keyword leads to every production that
; writes it, and a production to itself -- but not one that is named like
; the keyword it writes (If and 'if'), which that keyword's line leads to.
; The chapters say where a keyword is explained; an index files these
; places with those. With #f here the productions have no lines of their
; own, and a production is found by the keyword it writes alone.
(define %index-productions% #t)

(define (writes-keyword? syntax-node word)
    (not (node-list-empty?
        (node-list-filter
            (lambda (content)
                (and (link content) (string=? (link content) word) (string=? (type content) "keyword")))
            (children syntax-node)))))

(define (index-term zone primary) ($
"<indexterm zone=\""zone"\"><primary>"primary"</primary></indexterm>
"
))

(define (generate-grammar-index) ($
    (apply-to-selected-children "keyword" (lambda (keyword)
        (let ((zone (apply-to-selected-children "syntax" (lambda (syntax-node)
                        (if (writes-keyword? syntax-node (id keyword))
                            ($ " prod."(id syntax-node))
                            "")))))
            (if (string=? zone "")
                ""
                (index-term (substring zone 1 (string-length zone))
                    ($ "<code>"(id keyword)"</code> (keyword)"))))))
    (if %index-productions%
        (apply-to-selected-children "syntax" (lambda (syntax-node)
            (if (writes-keyword? syntax-node (downcase-string (id syntax-node)))
                ""
                (index-term ($ "prod."(id syntax-node))
                    ($ "<code>"(id syntax-node)"</code> (production)")))))
        "")
))

(define (generate-grammar-doc) ($
    (generate-grammar-index)
"<productionset xmlns=\"http://docbook.org/ns/docbook\">
"
    (apply-to-selected-children "syntax" (lambda (syntax-node) ($
"
  <production xml:id=\"prod."(id syntax-node)"\">
    <lhs>"(id syntax-node)"</lhs>
    <rhs>"
        (if (abstract? syntax-node)
            ; Abstract syntax - alternatives separated by |
            (let ((children-list (node-list->list (children syntax-node))))
                (apply $ (map-with-index
                    (lambda (content idx) ($
                        (if (> idx 0) " | " "")
                        "<nonterminal def=\"prod."(link content)"\">"(link content)"</nonterminal>"
                    ))
                    children-list
                ))
            )
            ; Concrete syntax - sequence of content
            (apply-to-children-of syntax-node (lambda (content) ($
                (case (type content)
                    (("syntax") ($
                        "<nonterminal def=\"prod."(link content)"\">"(link content)"</nonterminal>"
                        (cond
                            ((and (multiple? content) (optional? content)) "*")
                            ((multiple? content) "+")
                            ((optional? content) "?")
                            (else "")
                        )
                        " "
                    ))
                    (("keyword") ($
                        "'"(id (element-with-id (link content)))"' "
                    ))
                    (("punctuation") ($
                        "'"(value (element-with-id (link content)))"' "
                    ))
                    (("identifier") ($
                        "IDENTIFIER"
                        (if (optional? content) "?" "")
                        " "
                    ))
                    (("attribute") ($
                        "ATTRIBUTE"
                        (if (optional? content) "?" "")
                        " "
                    ))
                    (("literal") "LITERAL ")
                    (("colon") ($
                        "':'"
                        (if (optional? content) "?" "")
                        " "
                    ))
                    (else "")
                )
            )))
        )
"</rhs>
  </production>
"   )))
"
</productionset>
"
))

; Helper to map with index
(define (map-with-index proc lst)
    (let loop ((lst lst) (idx 0) (result '()))
        (if (null? lst)
            (reverse result)
            (loop (cdr lst) (+ idx 1) (cons (proc (car lst) idx) result)))))
]]>
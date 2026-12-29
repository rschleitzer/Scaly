;; links.dsl -- references and links.
;;
;; A reference to nothing is no error here: between two steps of an editor
;; an xref has no target yet, and a link no address. It is set as "???",
;; or as its own text.

(define (link-look content)
  (if %link-color%
      (make sequence color: %link-color% content)
      content))

;; The book of a set that is set alone (%set-book%): the element that has
;; the ID, where it is a book; an empty list where none is asked for, and
;; for an ID no book has.
(define (set-book)
  (let ((book (if %set-book% (target-of %set-book%) (empty-node-list))))
    (if (and (not (node-list-empty? book)) (equal? (gi book) "book"))
        book
        (empty-node-list))))

;; Is this element on no page here: in another book than the one that
;; is set alone?
(define (not-on-a-page? to)
  (let ((book (set-book)))
    (and (not (node-list-empty? book))
         (let loop ((n to))
           (cond ((node-list-empty? n) #t)
                 ((node-list=? n book) #f)
                 (else (loop (parent n))))))))

;; What references.dsl asks of whoever sets a reference. The page an
;; element begins on, behind the word for it ("page 12") where a key of
;; the words is given; #f for an element that is on no page here.
(define (reference-page to key)
  (if (not-on-a-page? to)
      #f
      (sosofo-append
        (if key (literal (gentext key to) " ") (empty-sosofo))
        (page-of to))))

;; A text in italics (italic?), or as the text around it.
(define (reference-posture italic? content)
  (make sequence
    font-posture: (if italic? 'italic (inherited-font-posture))
    content))

;; An address written out is a name: a line may end in it as in one
;; (inlines.dsl).
(define (address-text before href after)
  (make sequence
      break-after-chars: (name-after)
      break-before-chars: (name-before)
      hyphenation-remain-char-count: (name-least (inherited-hyphenation-remain-char-count))
      hyphenation-push-char-count: (name-least (inherited-hyphenation-push-char-count))
      word-wrap-char: (name-sign)
      (literal before href after)))

;; A link to an address.
(define (link-to-address href content)
  (make link
    destination: (sgml-document-address href "")
    (link-look content)))

;; A link to an element of the document. To one that is on no page here
;; -- in another book of a set of which one book is set -- there is no
;; way: what would be the link is text.
(define (link-to-node to content)
  (if (not-on-a-page? to)
      content
      (make link
        destination: (node-list-address to)
        content)))

;; A reference to an element: a link with the look of one, or text.
(define (reference-link to content)
  (if (not-on-a-page? to)
      content
      (link-to-node to (link-look content))))

;; The content of an element with the link its attributes ask for around
;; it: xlink:href leads to an address, linkend to an element, the def of
;; a nonterminal to its production (references.dsl, referred). None of
;; them: the content alone.
(define (linked content)
  (let ((nd (current-node)))
    (in-language-line
      (let ((href (attr-text "xlink:href" nd)))
        (if href
            (link-to-address href content)
            (let ((to (referred nd)))
              (if (node-list-empty? to)
                  content
                  (link-to-node to content))))))))

;; ------------------------------------------------------------------- link

;; A link with text is its text; one without is the address it leads to,
;; or what a reference to its target says.
(element link
  (let* ((nd (current-node))
         (href (attr-text "xlink:href"))
         (to (target-of (attr "linkend")))
         (empty? (empty-element? nd)))
    (cond (href
           (link-to-address href
             (if empty?
                 (address-text "" href "")
                 (sosofo-append
                   (process-children)
                   (if (and %show-ulinks%
                            (not (noted-link? nd))
                            (not (equal? (string-trim (data nd)) href)))
                       (address-text " (" href ")")
                       (empty-sosofo))
                   (link-note nd)))))
          ((not (node-list-empty? to))
           (reference-link to
             (if empty?
                 (let ((end (target-of (attr "endterm"))))
                   (if (node-list-empty? end)
                       (reference-to to)
                       (in-other-book to (with-mode again (process-node-list (children end))))))
                 (process-children))))
          (else (make sequence (process-children))))))

;; A link into another document. Where that is a book of the same set
;; -- a part of this document -- it leads to the place it names
;; (references.dsl, olink-target), with its own text or with what a
;; reference to the place says. Any other is its own text, or the
;; document and the place it names: there is no database of other
;; documents.
(element olink
  (let ((href (attr-text "xlink:href"))
        (to (olink-target))
        (empty? (empty-element? (current-node))))
    (cond ((not (node-list-empty? to))
           (reference-link to (if empty? (reference-said to) (process-children))))
          (empty?
           (make sequence
             font-posture: 'italic
             (literal (olink-said))))
          (href (link-to-address href (process-children)))
          (else (make sequence (process-children))))))

;; ------------------------------------------------------------------- xref

(element xref
  (let ((to (target-of (attr "linkend"))))
    (if (node-list-empty? to)
        (make sequence (literal (gentext "xref-missing")))
        (reference-link to (xref-text)))))

;; The parts of an extended link say where it goes and are nothing on a
;; page.
(element locator (empty-sosofo))
(element arc (empty-sosofo))

;; A reference to another entry of a glossary: the element an attribute
;; names, as a link, or the element's own text.
(define (reference-or-content attribute)
  (let ((to (target-of (attr attribute))))
    (if (and (not (node-list-empty? to)) (empty-element? (current-node)))
        (link-to-node to (reference-to to))
        (process-children))))

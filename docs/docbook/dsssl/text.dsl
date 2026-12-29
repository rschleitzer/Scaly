;; text.dsl -- the words the stylesheet writes itself, by language.
;;
;; A language is a list of words by their keys (text-en.dsl, text-de.dsl),
;; and a new one is a file like those with its name added to
;; (words-of ...) below. A key a language has not is taken from English,
;; and a language the stylesheet has not is set with %default-language%:
;; no document is refused for its language. A language says its own
;; name under the key "language-name" ("Deutsch"): what leads to a text
;; in it is written with that.

;; The language of a node: the nearest xml:lang (or lang) above it, its
;; first two letters.
(define (language-of #!optional (nd (current-node)))
  (if %gentext-language%
      %gentext-language%
      (let* ((own (inherited-attribute-string "xml:lang" nd))
             (said (if own own (inherited-attribute-string "lang" nd))))
        (if (and said (>= (string-length said) 2))
            (known-language (substring said 0 2))
            %default-language%))))

;; The language and the country an element says itself (xml:lang "en",
;; "en-US", "de_AT"), as the symbols the engine parts words by: 'EN, 'US.
;; #f where it says none.
(define %capitals%
  '((#\a . #\A) (#\b . #\B) (#\c . #\C) (#\d . #\D) (#\e . #\E) (#\f . #\F) (#\g . #\G)
    (#\h . #\H) (#\i . #\I) (#\j . #\J) (#\k . #\K) (#\l . #\L) (#\m . #\M) (#\n . #\N)
    (#\o . #\O) (#\p . #\P) (#\q . #\Q) (#\r . #\R) (#\s . #\S) (#\t . #\T) (#\u . #\U)
    (#\v . #\V) (#\w . #\W) (#\x . #\X) (#\y . #\Y) (#\z . #\Z)))

(define (in-capitals s)
  (list->string
    (map (lambda (c) (let ((known (assoc c %capitals%))) (if known (cdr known) c)))
         (string->list s))))

(define (said-language-string nd)
  (let ((own (attribute-string "xml:lang" nd)))
    (if own own (attribute-string "lang" nd))))

(define (language-symbol said)
  (if (and said (>= (string-length said) 2))
      (string->symbol (in-capitals (substring said 0 2)))
      #f))

(define (country-symbol said)
  (if (and said
           (>= (string-length said) 5)
           (member (string-ref said 2) '(#\- #\_)))
      (string->symbol (in-capitals (substring said 3 5)))
      #f))

;; Has this element a language of its own?
(define (own-language? #!optional (nd (current-node)))
  (and (gi nd) (language-symbol (said-language-string nd)) #t))

;; A block, or a piece of a line, of an element that says its language:
;; set in it -- words are parted by the patterns of the language
;; (%hyphenation%), which is inherited by all that is in it.
(define (in-language block)
  (if (own-language?)
      (make display-group
        language: (language-symbol (said-language-string (current-node)))
        country: (country-symbol (said-language-string (current-node)))
        block)
      block))

(define (in-language-line piece)
  (if (own-language?)
      (make sequence
        language: (language-symbol (said-language-string (current-node)))
        country: (country-symbol (said-language-string (current-node)))
        piece)
      piece))

;; The same of the nearest element at or above a node that says one: the
;; language of a sequence of pages.
(define (language-above nd)
  (let ((said (let ((own (inherited-attribute-string "xml:lang" nd)))
                (if own own (inherited-attribute-string "lang" nd)))))
    (let ((symbol (language-symbol said)))
      (if symbol symbol (language-symbol %default-language%)))))

(define (country-above nd)
  (country-symbol (let ((own (inherited-attribute-string "xml:lang" nd)))
                    (if own own (inherited-attribute-string "lang" nd)))))

;; A language the stylesheet has the words of, as it names it; #f for
;; any other.
(define (language-known two)
  (cond ((member two '("en" "EN" "En")) "en")
        ((member two '("de" "DE" "De")) "de")
        (else #f)))

(define (known-language two)
  (let ((known (language-known two)))
    (if known known %default-language%)))

;; The name a language has in itself -- "Deutsch" for "de", "de-AT" --,
;; for what leads to a text in it; the language as it is said where the
;; stylesheet has not its words.
(define (language-own-name said)
  (let* ((known (if (>= (string-length said) 2) (language-known (substring said 0 2)) #f))
         (own (if known (assoc "language-name" (words-of known)) #f)))
    (if own (cadr own) said)))

(define (words-of language)
  (cond ((equal? language "de") %words-de%)
        (else %words-en%)))

;; A word by its key, in the language of a node.
(define (gentext key #!optional (nd (current-node)))
  (let ((own (assoc key (words-of (language-of nd)))))
    (if own
        (cadr own)
        (let ((english (assoc key %words-en%)))
          (if english (cadr english) "")))))

;; The word for an element by its name ("Chapter"), "" where the language
;; has none.
(define (element-word nd)
  (gentext (gi nd) nd))

;; ------------------------------------------------------------------ markup

;; The name of an element, an attribute, an entity, as markup writes it.
;; (The less-than sign and the ampersand are written by their numbers: this
;; file is read as SGML, and a less-than sign before an exclamation mark, a
;; question mark, a slash or a letter is markup there -- in a string too,
;; and without a message where what follows happens to end it.)
(define (tag-open class)
  (cond ((equal? class "starttag") "\U-003C;")
        ((equal? class "endtag") "\U-003C;/")
        ((equal? class "emptytag") "\U-003C;")
        ((equal? class "genentity") "\U-0026;")
        ((equal? class "paramentity") "%")
        ((equal? class "numcharref") "\U-0026;#")
        ((equal? class "pi") "\U-003C;?")
        ((equal? class "xmlpi") "\U-003C;?")
        ((equal? class "comment") "\U-003C;!--")
        (else "")))

(define (tag-close class)
  (cond ((equal? class "starttag") ">")
        ((equal? class "endtag") ">")
        ((equal? class "emptytag") "/>")
        ((equal? class "genentity") ";")
        ((equal? class "paramentity") ";")
        ((equal? class "numcharref") ";")
        ((equal? class "pi") ">")
        ((equal? class "xmlpi") "?>")
        ((equal? class "comment") "--\U-003E;")
        (else "")))

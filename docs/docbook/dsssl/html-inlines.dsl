;; html-inlines.dsl -- what stands in a line of text, in HTML; links and
;; references; the names of persons.
;;
;; An element in a line is the element of HTML that says what it is --
;; em, code, kbd, var, abbr, cite --, or a span; either has the name of
;; the DocBook element as its class, by which the style sheet knows it.
;; Where the element refers to something (linkend, xlink:href: any
;; element may) a link stands around it.

;; The element of HTML for an element in a line; a span for every other.
(define %html-line-names%
  '(("foreignphrase" "i") ("wordasword" "i") ("citetitle" "cite")
    ("lineannotation" "i") ("subscript" "sub") ("superscript" "sup")
    ("abbrev" "abbr") ("acronym" "abbr")
    ("computeroutput" "samp") ("userinput" "kbd") ("keycap" "kbd")
    ("parameter" "var") ("replaceable" "var") ("nonterminal" "var")
    ("command" "b")
    ("code" "code") ("literal" "code") ("classname" "code") ("constant" "code")
    ("filename" "code") ("function" "code") ("methodname" "code")
    ("option" "code") ("prompt" "code") ("varname" "code") ("uri" "code")
    ("envar" "code") ("errorcode" "code") ("errorname" "code")
    ("exceptionname" "code") ("interfacename" "code") ("package" "code")
    ("property" "code") ("returnvalue" "code") ("symbol" "code")
    ("systemitem" "code") ("token" "code") ("type" "code") ("markup" "code")
    ("enumname" "code") ("enumidentifier" "code") ("enumvalue" "code")
    ("macroname" "code") ("templatename" "code") ("typedefname" "code")
    ("unionname" "code") ("buildtarget" "code") ("initializer" "code")
    ("modifier" "code") ("keycode" "code") ("keysym" "code")
    ("template" "code") ("specializedtemplate" "code") ("tag" "code")
    ("email" "code") ("lhs" "code") ("rhs" "code")))

(define (line-name g)
  (let ((known (assoc g %html-line-names%)))
    (if known (cadr known) "span")))

;; ... of a node: a command, heavy in the text, is in a line of the index
;; a name like the others (inlines.dsl) -- code, its class still what it
;; is.
(define (line-name-of nd)
  (if (command-in-index? nd)
      "code"
      (line-name (gi nd))))

(define (command-in-index? nd)
  (and (equal? (gi nd) "command")
       (inside? nd '("indexterm" "indexentry"))))

;; The elements that are a piece of a line wherever they stand, also
;; right in an element that holds no text: the parts of a name, of an
;; address, of an entry of a bibliography. (Any other element is one
;; where what it stands in is: structure.dsl, set-in-line?.)
(define %html-line-always%
  '("abbrev" "acronym" "application" "artpagenums" "authorinitials"
    "bibliocoverage" "bibliorelation" "bibliosource" "buildtarget"
    "citebiblioid" "citerefentry" "citetitle" "city" "classname" "code"
    "command" "computeroutput" "confdates" "confnum" "confsponsor"
    "conftitle" "constant" "contractnum" "contractsponsor" "contrib"
    "country" "database" "date" "enumidentifier" "enumitemdescription"
    "enumname" "enumvalue" "envar" "errorcode" "errorname" "errortext"
    "errortype" "exceptionname" "fax" "filename" "firstname"
    "foreignphrase" "function" "givenname" "guibutton" "guiicon"
    "guilabel" "guimenu" "guimenuitem" "guisubmenu" "hardware"
    "initializer" "interfacename" "issuenum" "jobtitle" "keycap" "keycode"
    "keysym" "lineage" "literal" "macroname" "markup" "methodname"
    "modifier" "mousebutton" "nonterminal" "option" "org" "orgdiv"
    "orgname" "otheraddr" "othername" "package" "pagenums" "parameter"
    "person" "phone" "phrase" "pob" "postcode" "productname"
    "productnumber" "prompt" "property" "refentrytitle" "replaceable"
    "returnvalue" "revnumber" "seriesvolnums" "shortaffil"
    "specializedtemplate" "state" "street" "surname" "symbol" "systemitem"
    "template" "templatename" "termdef" "token" "type" "typedefname"
    "unionname" "uri" "userinput" "varname" "wordasword" "lhs" "rhs"))

;; ------------------------------------------------------------------- names

;; A NAME in a line of text -- what the typewriter face sets, a command,
;; an address written out -- ends its line where the printed page ends
;; it (%name-wrap% and its parameters, param.dsl; the rule is the
;; engine's, said again here because a browser knows none of it):
;;
;;   A run of the characters a line may end behind or before has ONE
;;   place: before the first character of it a line may end before
;;   (book | .xml); else, where its last character is another than the
;;   one before it, before that (key: | -default); else behind it
;;   (docbook/ | dsssl, https:// | example.org). It has a place only
;;   between a letter or digit before it and one behind it, not between
;;   two digits (0.2.38), and only with %name-wrap-min% letters or
;;   digits of its word before the place and as many behind it.
;;
;; At such a place stands a wbr, which is nothing but the leave to end
;; the line there: what is copied from a page is the name. And where
;; the rule gives NO place behind a hyphen or a slash, a browser would
;; end a line there all the same -- behind every hyphen, also that of
;; -t --: the character is held together with the one behind it (a span
;; that is not broken), so a short name goes to the next line whole. A
;; name that is still wider than its line -- in a narrow cell -- is
;; broken where the line ends, which the style sheet allows; a browser
;; has no sign for that, and does not take a place with fewer letters
;; first as the printed page does. Nothing of it in a listing.

;; The characters a browser ends a line behind by itself.
(define %html-name-held% '(#\- #\/))

(define (white? c)
  (if (member c '(#\space #\U-000A #\U-0009 #\U-000D)) #t #f))

;; (a letter or a digit: what is no sign of filing.dsl and no white space)
(define (name-letter? c)
  (not (or (white? c) (member c %index-signs%))))

(define (name-digit? c)
  (if (member c '(#\0 #\1 #\2 #\3 #\4 #\5 #\6 #\7 #\8 #\9)) #t #f))

(define (in-string? c s)
  (let loop ((i 0))
    (cond ((= i (string-length s)) #f)
          ((equal? (string-ref s i) c) #t)
          (else (loop (+ i 1))))))

(define (letters-in s from to)
  (let loop ((i from) (n 0))
    (if (>= i to)
        n
        (loop (+ i 1) (if (name-letter? (string-ref s i)) (+ n 1) n)))))

;; The place of the run [a, b) in the word [ws, we) of a text, as where
;; the line may end -- before the character at that place --, or #f.
(define (run-place s ws we a b before least)
  (if (and (> a ws) (< b we)
           (name-letter? (string-ref s (- a 1)))
           (name-letter? (string-ref s b))
           (not (and (name-digit? (string-ref s (- a 1))) (name-digit? (string-ref s b)))))
      (let ((p (let first ((k a))
                 (cond ((= k b)
                        (if (and (>= (- b a) 2)
                                 (not (equal? (string-ref s (- b 1)) (string-ref s (- b 2)))))
                            (- b 1)
                            b))
                       ((in-string? (string-ref s k) before) k)
                       (else (first (+ k 1)))))))
        (if (and (>= (letters-in s ws p) least) (>= (letters-in s p we) least)) p #f))
      #f))

;; What is held together in that run: each of %html-name-held% with the
;; character behind it, where no line may end between the two. Added to
;; a list of (from . to), the last first; neighbours are one.
(define (held-in s a b we place after holds)
  (let loop ((h a) (holds holds))
    (cond ((= h b) holds)
          ((and (member (string-ref s h) %html-name-held%)
                (in-string? (string-ref s h) after)
                (< (+ h 1) we)
                (not (equal? place (+ h 1))))
           (loop (+ h 1)
                 (if (and (not (null? holds)) (= (cdr (car holds)) (+ h 1)))
                     (cons (cons (car (car holds)) (+ h 2)) (cdr holds))
                     (cons (cons h (+ h 2)) holds))))
          (else (loop (+ h 1) holds)))))

;; The plan of a text: the places a line may end at, and what is held
;; together, both in the order of the text -- (places holds).
(define (name-plan s)
  (let ((n (string-length s))
        (after (name-after))
        (before (name-before))
        (least (if %name-wrap-min% %name-wrap-min% 0)))
    (let words ((i 0) (breaks '()) (holds '()))
      (cond ((= i n) (list (reverse breaks) (reverse holds)))
            ((white? (string-ref s i)) (words (+ i 1) breaks holds))
            (else
             (let ((we (let end ((k i))
                         (if (or (= k n) (white? (string-ref s k))) k (end (+ k 1))))))
               (let runs ((j i) (breaks breaks) (holds holds))
                 (cond ((>= j we) (words we breaks holds))
                       ((not (or (in-string? (string-ref s j) after) (in-string? (string-ref s j) before)))
                        (runs (+ j 1) breaks holds))
                       (else
                        (let* ((b (let end ((k j))
                                    (if (and (< k we)
                                             (or (in-string? (string-ref s k) after)
                                                 (in-string? (string-ref s k) before)))
                                        (end (+ k 1))
                                        k)))
                               (place (run-place s i we j b before least)))
                          (runs b
                                (if place (cons place breaks) breaks)
                                (held-in s j b we place after holds))))))))))))

(define (wbr) (make empty-element gi: "wbr"))

;; The stretch [from, to) of a text with its plan: its characters, a wbr
;; at each place in it and at its ends, a span around what is held
;; together. (What is held across the end of the stretch -- into an
;; element that stands in the name -- is not.)
(define (name-stretch s from to plan)
  (let loop ((i from) (breaks (car plan)) (holds (cadr plan)) (out (empty-sosofo)))
    (cond ((and (not (null? breaks)) (< (car breaks) i)) (loop i (cdr breaks) holds out))
          ((and (not (null? holds)) (or (< (car (car holds)) i) (> (cdr (car holds)) to)))
           (loop i breaks (cdr holds) out))
          ((and (not (null? breaks)) (= (car breaks) i) (<= i to))
           (loop i (cdr breaks) holds (sosofo-append out (wbr))))
          ((>= i to) out)
          ((and (not (null? holds)) (= (car (car holds)) i))
           (loop (cdr (car holds)) breaks (cdr holds)
                 (sosofo-append out
                   (h "span" '(("class" "nb")) (literal (substring s i (cdr (car holds))))))))
          (else
           (let* ((place (if (and (not (null? breaks)) (< (car breaks) to)) (car breaks) to))
                  (stop (if (and (not (null? holds)) (< (car (car holds)) place)) (car (car holds)) place)))
             (loop stop breaks holds (sosofo-append out (literal (substring s i stop)))))))))

;; A text that is a name: an address written out.
(define (name-text s)
  (if %name-wrap%
      (name-stretch s 0 (string-length s) (name-plan s))
      (literal s)))

;; The runs of white space of a text that have a character on either
;; side, each with those two: (from . to), in the order of the text.
(define (blanks-held s)
  (let ((n (string-length s)))
    (let loop ((i 1) (out '()))
      (cond ((>= i n) (reverse out))
            ((white? (string-ref s i))
             (let ((j (let end ((k i))
                        (if (and (< k n) (white? (string-ref s k))) (end (+ k 1)) k))))
               (loop (+ j 1)
                     (if (and (< j n) (not (white? (string-ref s (- i 1)))))
                         (cons (cons (- i 1) (+ j 1)) out)
                         out))))
            (else (loop (+ i 1) out))))))

;; Two lists of what is held together as one, in the order of the text:
;; what overlaps is one.
(define (merged-holds a b)
  (let loop ((a a) (b b) (out '()))
    (if (and (null? a) (null? b))
        (reverse out)
        (let* ((first? (or (null? b) (and (not (null? a)) (<= (car (car a)) (car (car b))))))
               (next (if first? (car a) (car b)))
               (a (if first? (cdr a) a))
               (b (if first? b (cdr b))))
          (if (and (not (null? out)) (< (car next) (cdr (car out))))
              (loop a b
                    (cons (cons (car (car out))
                                (if (> (cdr next) (cdr (car out))) (cdr next) (cdr (car out))))
                          (cdr out)))
              (loop a b (cons next out)))))))

;; The plan of what an element holds: that of a name; and in an option
;; or a command a blank is held to the characters beside it, so that
;; "-t pdf" stays in one line (%name-keep-blanks%, structure.dsl).
(define (element-plan nd s)
  (let ((plan (if (name-kind? (gi nd)) (name-plan s) (list '() '()))))
    (if (name-bound? nd)
        (list (car plan) (merged-holds (cadr plan) (blanks-held s)))
        plan)))

;; What a name holds: its text with the places a line may end at, the
;; elements in it by their own rules.
(define (name-children nd)
  (let* ((s (data nd))
         (plan (element-plan nd s)))
    (cond ((and (null? (car plan)) (null? (cadr plan))) (process-children))
          ((node-list-empty? (first-element nd)) (name-stretch s 0 (string-length s) plan))
          (else
           (let loop ((nl (children nd)) (from 0) (at 0) (out (empty-sosofo)))
             (cond ((node-list-empty? nl) (sosofo-append out (name-stretch s from at plan)))
                   ((gi (node-list-first nl))
                    (let ((behind (+ at (string-length (data (node-list-first nl))))))
                      (loop (node-list-rest nl) behind behind
                            (sosofo-append out
                              (name-stretch s from at plan)
                              (process-node-list (node-list-first nl))))))
                   (else
                    (loop (node-list-rest nl) from
                          (+ at (string-length (data (node-list-first nl))))
                          out))))))))

;; Is this element a name: what HTML has code or samp for, a parameter,
;; what is typed, a command? Not in a listing, which keeps its lines.
(define %html-kept-lines%
  '("programlisting" "screen" "synopsis" "literallayout" "classsynopsisinfo"
    "funcsynopsisinfo" "synopsisinfo"))

(define (name-kind? g)
  (if (or (member (line-name g) '("code" "samp"))
          (member g '("parameter" "nonterminal" "userinput" "command")))
      #t
      #f))

(define (name-element? nd)
  (and (or (and %name-wrap% (name-kind? (gi nd))) (name-bound? nd))
       (not (inside? nd %html-kept-lines%))))

;; What the current element holds, in a line: as a name where it is one.
(define (line-children)
  (if (name-element? (current-node))
      (name-children (current-node))
      (process-children)))

;; An element in a line, with what is given in it.
(define (in-line content)
  (linked (el (line-name-of (current-node)) content)))

;; ------------------------------------------------------------------ links

;; What references.dsl asks of whoever sets a reference: an HTML page has
;; no number, and a title that is cited is a cite.
(define (reference-page to key) #f)

(define (reference-posture italic? content)
  (if italic? (h "cite" '() content) content))

(define (link-to-address href content)
  (h "a" (list (list "href" href)) content))

(define (link-to-node to content)
  (h "a" (list (list "href" (address-of to))) content))

;; What is given with the link the attributes of the current node ask
;; for around it: xlink:href leads to an address, linkend to an element,
;; the def of a nonterminal to its production (references.dsl,
;; referred). None of them: what is given alone.
(define (linked content)
  (let* ((nd (current-node))
         (href (attr-text "xlink:href" nd)))
    (if href
        (link-to-address href content)
        (let ((to (referred nd)))
          (if (node-list-empty? to)
              content
              (link-to-node to content))))))

;; A link with text is its text; one without is the address it leads to,
;; or what a reference to its target says.
(element link
  (let* ((nd (current-node))
         (href (attr-text "xlink:href"))
         (to (target-of (attr "linkend")))
         (empty? (empty-element? nd)))
    (cond (href
           (el-with "a" (list (list "href" href))
             (if empty?
                 (name-text href)
                 (sosofo-append
                   (process-children)
                   (if (and %show-ulinks% (not (equal? (string-trim (data nd)) href)))
                       (sosofo-append (literal " (") (name-text href) (literal ")"))
                       (empty-sosofo))))))
          ((not (node-list-empty? to))
           (el-with "a" (list (list "href" (address-of to)))
             (if empty?
                 (let ((end (target-of (attr "endterm"))))
                   (if (node-list-empty? end)
                       (reference-to to)
                       (in-other-book to (with-mode again (process-node-list (children end))))))
                 (process-children))))
          (else (el "span" (process-children))))))

;; A link into another document. Where that is a book of the same set
;; -- a part of this document -- it leads to the place it names
;; (references.dsl, olink-target), from the directory of one book into
;; that of the other, with its own text or with what a reference to the
;; place says. Any other is its own text, or the document and the place
;; it names.
(element olink
  (let ((href (attr-text "xlink:href"))
        (to (olink-target))
        (empty? (empty-element? (current-node))))
    (cond ((not (node-list-empty? to))
           (el-with "a" (list (list "href" (address-of to)))
             (if empty? (reference-said to) (process-children))))
          (empty? (el "span" (literal (olink-said))))
          (href (el-with "a" (list (list "href" href)) (process-children)))
          (else (el "span" (process-children))))))

(element xref
  (let ((to (target-of (attr "linkend"))))
    (if (node-list-empty? to)
        (el "span" (literal (gentext "xref-missing")))
        (el-with "a" (list (list "href" (address-of to))) (xref-text)))))

;; A reference to another entry of a glossary: the element an attribute
;; names, as a link, or the element's own text.
(define (reference-or-content attribute)
  (let ((to (target-of (attr attribute))))
    (if (and (not (node-list-empty? to)) (empty-element? (current-node)))
        (link-to-node to (reference-to to))
        (process-children))))

(element biblioref
  (let ((to (target-of (attr "linkend"))))
    (el "span"
      (literal "[")
      (if (node-list-empty? to)
          (literal (gentext "xref-missing"))
          (link-to-node to
            (let ((said (entry-reference to)))
              (if said said (literal (attr "linkend"))))))
      (literal "]"))))

;; ---------------------------------------------------------------- emphasis

(element emphasis
  (linked
    (el (if (member (attr "role") '("strong" "bold")) "strong" "em")
      (process-children))))

;; A quotation in the line: the marks of the language, the inner ones
;; where it stands in another.
(define (quoted)
  (let ((inner? (odd? (depth-in (current-node) '("quote")))))
    (sosofo-append
      (literal (gentext (if inner? "quote-open-nested" "quote-open")))
      (process-children)
      (literal (gentext (if inner? "quote-close-nested" "quote-close"))))))

(element quote (in-line (quoted)))

(define (trademarked)
  (sosofo-append
    (process-children)
    (literal (let ((class (attr "class")))
               (cond ((equal? class "copyright") "\U-00A9;")
                     ((equal? class "registered") "\U-00AE;")
                     ((equal? class "service") "\U-2120;")
                     (else "\U-2122;"))))))

(element trademark (in-line (trademarked)))

;; The name of an element, an attribute, an entity, as markup writes it.
(define (tagged)
  (let ((class (attr "class")))
    (sosofo-append
      (literal (tag-open class))
      (line-children)
      (literal (tag-close class)))))

(element tag (in-line (tagged)))

(define (bracketed open close)
  (sosofo-append (literal open) (process-children) (literal close)))

(element optional (in-line (bracketed "[" "]")))
(element citation (in-line (bracketed "[" "]")))
(element shortcut (in-line (bracketed " (" ")")))
(element funcparams (in-line (bracketed "(" ")")))

(element manvolnum
  (if (equal? (gi (parent (current-node))) "citerefentry")
      (in-line (bracketed "(" ")"))
      (in-line (process-children))))

;; An address of mail is a link that writes to it.
(element email
  (let ((address (string-trim (data (current-node)))))
    (if (or (equal? address "") (attr-text "xlink:href") (attr-text "linkend"))
        (in-line (line-children))
        (el-with "a" (list (list "href" (string-append "mailto:" address)))
          (line-children)))))

;; The letter of a label that a key chooses.
(element accel (el "u" (process-children)))

;; Keys pressed together or one after the other: "Ctrl+B", "Esc x".
(define (keys-joined)
  (let ((joint (let ((action (attr "action")))
                 (cond ((equal? action "seq") " ")
                       ((member action '("press" "click" "double-click" "other")) "-")
                       (else "+")))))
    (spaced-children joint)))

(element keycombo (in-line (keys-joined)))

;; The way through menus: "File > Save as", with an arrow between.
(define (menus-chosen)
  (let loop ((nl (element-children (current-node))) (first? #t) (out (empty-sosofo)))
    (if (node-list-empty? nl)
        out
        (let ((nd (node-list-first nl)))
          (loop (node-list-rest nl)
                (if (equal? (gi nd) "shortcut") first? #f)
                (sosofo-append out
                  (if (or first? (equal? (gi nd) "shortcut"))
                      (empty-sosofo)
                      (literal " \U-2192; "))
                  (process-node-list nd)))))))

(element menuchoice (in-line (menus-chosen)))

;; ------------------------------------------------------------------- names

;; The name of a person. Written out in the document it is set as it
;; stands; made of parts alone it is put together in their order
;; (structure.dsl).
(define (person-named)
  (let ((nd (current-node)))
    (if (or (own-text? nd) (node-list-empty? (children-in nd %name-parts%)))
        (process-children)
        (name-in-order nd))))

(element personname (in-line (person-named)))

;; An honorific has its point behind it where the document gives it none.
(define (honoured)
  (let* ((text (string-trim (data (current-node))))
         (n (string-length text)))
    (sosofo-append
      (process-children)
      (if (and (> n 0)
               (> (string-length %honorific-punctuation%) 0)
               (not (ends-with? text %honorific-punctuation%)))
          (literal %honorific-punctuation%)
          (empty-sosofo)))))

(element honorific (in-line (honoured)))

;; A few words about a person: blocks; in a line their text.
(element personblurb
  (if (set-in-line? (parent (current-node)))
      (el "span" (literal (text-of (current-node))))
      (elb "div" (process-children))))

;; ------------------------------------------------- a text shown again

;; Where a text is shown again -- a title in the contents, in the line of
;; the pages a page stands in, in a reference -- an element in it is what
;; it is in its line, WITHOUT its name: a page says an id once. (The mode
;; is that of labels.dsl, where a footnote, an index term and an anchor
;; are nothing in it.)
(define (again content)
  (h (line-name-of (current-node)) (list (list "class" (gi (current-node))))
    content))

(mode again
  (element emphasis
    (h (if (member (attr "role") '("strong" "bold")) "strong" "em") '()
      (process-children)))
  (element quote (again (quoted)))
  (element trademark (again (trademarked)))
  (element tag (again (tagged)))
  (element optional (again (bracketed "[" "]")))
  (element citation (again (bracketed "[" "]")))
  (element keycombo (again (keys-joined)))
  (element menuchoice (again (menus-chosen)))
  (element personname (again (person-named)))
  (element honorific (again (honoured)))
  (element footnoteref (empty-sosofo))
  (element alt (empty-sosofo))
  (element annotation (empty-sosofo))
  (element inlinemediaobject (empty-sosofo))
  (element olink (process-children))
  (element biblioref (empty-sosofo))
  (default
    (cond ((starts-with? (gi (current-node)) "mml:")
           (if %html-mathml%
               (h (substring (gi (current-node)) 4 (string-length (gi (current-node))))
                  (passed-but %mathml-attributes% '())
                 (process-children))
               (process-children)))
          (else (again (line-children))))))

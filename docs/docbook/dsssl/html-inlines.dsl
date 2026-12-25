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
;; for around it: xlink:href leads to an address, linkend to an element.
;; Neither: what is given alone.
(define (linked content)
  (let* ((nd (current-node))
         (href (attr-text "xlink:href" nd)))
    (if href
        (link-to-address href content)
        (let ((to (target-of (attr "linkend" nd))))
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
                 (literal href)
                 (sosofo-append
                   (process-children)
                   (if (and %show-ulinks% (not (equal? (string-trim (data nd)) href)))
                       (literal " (" href ")")
                       (empty-sosofo))))))
          ((not (node-list-empty? to))
           (el-with "a" (list (list "href" (address-of to)))
             (if empty?
                 (let ((end (target-of (attr "endterm"))))
                   (if (node-list-empty? end)
                       (reference-text to)
                       (with-mode again (process-node-list (children end)))))
                 (process-children))))
          (else (el "span" (process-children))))))

;; A link into another document is not resolved: its own text, or the
;; place it names.
(element olink
  (let ((href (attr-text "xlink:href")))
    (if (empty-element? (current-node))
        (el "span"
          (literal (let ((doc (attr-text "targetdoc"))
                         (ptr (attr-text "targetptr")))
                     (cond ((and doc ptr) (string-append doc ": " ptr))
                           (doc doc)
                           (ptr ptr)
                           (href href)
                           (else (gentext "xref-missing"))))))
        (if href
            (el-with "a" (list (list "href" href)) (process-children))
            (el "span" (process-children))))))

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
        (link-to-node to (reference-text to))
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
      (process-children)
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
        (in-line (process-children))
        (el-with "a" (list (list "href" (string-append "mailto:" address)))
          (process-children)))))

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
          (else (again (process-children))))))

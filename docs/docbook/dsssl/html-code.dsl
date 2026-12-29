;; html-code.dsl -- the words of a listing in colours, in HTML.
;;
;; A programlisting that says its language (language="dsssl") has its
;; comments, its strings, its keywords and its numbers -- of markup its
;; tags, attributes and references -- each in a span with a class of one
;; letter, and the style sheet gives each class its colour, light and
;; dark (%html-code-colors%). The text of the listing is cut into those
;; pieces here and nothing of it is changed: what stands in the page,
;; read without its elements, is the document's listing character for
;; character.
;;
;;   c  a comment            t  the name of a tag
;;   s  a string             a  the name of an attribute, a keyword
;;   k  a keyword                argument (name:)
;;   n  a number, a constant e  a reference (an entity), a variable ($x)
;;                           d  what opens a declaration or a
;;                              processing instruction
;;
;; (A processing instruction is read as a tag is, its pseudo-attributes
;; as attributes; in a declaration the strings, the words behind a
;; number sign and the references to parameter entities are told.)
;;
;; It is done for HTML alone. On the printed page the text of a listing
;; is the document's where it stands -- it is edited there --, and a
;; stylesheet that cut it into coloured pieces would write it anew as
;; its own.
;;
;; A language is told how it is read by a line of %html-code-languages%;
;; one that has none is not coloured. The pieces are found without
;; knowing the language's grammar: a comment from its sign to the end of
;; its line or to its closing sign, a string from its quotation mark to
;; the next one in its line, a word by the list of the language. An
;; element in a listing (a mark, a replaceable) is set by its own rule,
;; and the text is read anew behind it.

;; What a language is read by: its names; what begins a comment that
;; ends with its line; pairs of what opens and closes a comment; the
;; characters that open and close a string; the characters that are part
;; of a word beside letters and digits; its keywords; its constants; and
;; how it is read -- words (a language of words and signs), lisp (a word
;; is whatever stands between blanks and parentheses), markup, or shell
;; (words, and a variable behind a dollar sign).
(define %html-code-languages%
  (list
    (list '("dsssl" "scheme" "lisp") '(";") '() "\"" ""
          '("define" "let" "let*" "letrec" "lambda" "if" "cond" "case" "else" "and" "or"
            "quote" "quasiquote" "unquote" "make" "element" "mode" "root" "default" "id"
            "query" "style" "with-mode" "define-unit" "declare-flow-object-class"
            "declare-characteristic" "declare-initial-value" "declare-default-language"
            "declare-char-property" "add-char-properties" "define-language" "define-page-model"
            "define-column-set-model")
          '()
          'lisp)
    (list '("xml" "html" "xhtml" "sgml" "docbook" "svg" "mathml" "xsl" "xslt" "dtd") '() '() "\"'" "" '() '() 'markup)
    (list '("sh" "bash" "zsh" "shell" "console") '("#") '() "\"'" "_"
          '("if" "then" "else" "elif" "fi" "for" "in" "do" "done" "while" "until" "case"
            "esac" "function" "return" "exit" "export" "local" "set" "unset" "cd" "echo"
            "printf" "read" "shift" "trap" "source" "test" "eval" "exec")
          '("true" "false")
          'shell)
    (list '("python" "py") '("#") '() "\"'" "_"
          '("and" "as" "assert" "async" "await" "break" "class" "continue" "def" "del"
            "elif" "else" "except" "finally" "for" "from" "global" "if" "import" "in" "is"
            "lambda" "nonlocal" "not" "or" "pass" "raise" "return" "try" "while" "with"
            "yield")
          '("None" "True" "False")
          'words)
    (list '("javascript" "js" "typescript" "ts" "mjs") '("//") '(("/*" "*/")) "\"'`" "_$"
          '("async" "await" "break" "case" "catch" "class" "const" "continue" "default"
            "delete" "do" "else" "export" "extends" "finally" "for" "from" "function" "if"
            "import" "in" "instanceof" "let" "new" "of" "return" "static" "super" "switch"
            "this" "throw" "try" "typeof" "var" "void" "while" "yield" "interface" "type"
            "enum" "implements" "private" "public" "protected" "readonly" "as")
          '("true" "false" "null" "undefined" "NaN" "Infinity")
          'words)
    (list '("json") '() '() "\"" "_" '() '("true" "false" "null") 'words)
    (list '("c" "cpp" "c++" "h" "objc") '("//") '(("/*" "*/")) "\"'" "_"
          '("auto" "break" "case" "char" "class" "const" "continue" "default" "delete" "do"
            "double" "else" "enum" "extern" "float" "for" "goto" "if" "inline" "int" "long"
            "namespace" "new" "operator" "private" "protected" "public" "register"
            "return" "short" "signed" "sizeof" "static" "struct" "switch" "template"
            "this" "throw" "try" "typedef" "union" "unsigned" "using" "virtual" "void"
            "volatile" "while" "bool" "catch")
          '("true" "false" "NULL" "nullptr")
          'words)
    (list '("java" "csharp" "cs" "c#" "kotlin" "go" "rust" "swift") '("//") '(("/*" "*/")) "\"'" "_"
          '("abstract" "as" "async" "await" "break" "case" "catch" "class" "const"
            "continue" "default" "defer" "do" "else" "enum" "extends" "final" "finally"
            "fn" "for" "func" "fun" "go" "if" "impl" "implements" "import" "in" "interface"
            "internal" "is" "let" "match" "mut" "namespace" "new" "override" "package"
            "private" "protected" "pub" "public" "return" "static" "struct" "super"
            "switch" "this" "throw" "throws" "trait" "try" "type" "use" "using" "val" "var"
            "void" "while")
          '("true" "false" "null" "nil" "None" "Some")
          'words)
    (list '("scaly") '(";") '((";*" "*;")) "\"'`" "_"
          '("alignof" "and" "as" "atomic" "break" "case" "choose" "continue" "define" "delegate"
            "else" "extends" "extern" "for" "function" "if" "implement" "in" "init" "instruction"
            "intrinsic" "io" "is" "label" "lazy" "let" "linked" "loop" "macro" "match" "module"
            "mutable" "not" "operator" "or" "package" "pending" "private" "procedure" "reads"
            "relaxed" "repeat" "return" "returns" "shared" "sizeof" "throw" "throws" "trait"
            "try" "union" "use" "var" "when" "while" "xor")
          '("true" "false" "null" "this")
          'words)
    (list '("sql") '("--") '(("/*" "*/")) "'" "_"
          '("select" "from" "where" "insert" "into" "values" "update" "set" "delete" "create"
            "table" "drop" "alter" "add" "index" "view" "join" "inner" "left" "right" "outer"
            "on" "group" "by" "order" "having" "limit" "as" "and" "or" "not" "in" "is" "like"
            "between" "union" "distinct" "primary" "key" "foreign" "references" "default"
            "SELECT" "FROM" "WHERE" "INSERT" "INTO" "VALUES" "UPDATE" "SET" "DELETE" "CREATE"
            "TABLE" "DROP" "ALTER" "ADD" "INDEX" "VIEW" "JOIN" "INNER" "LEFT" "RIGHT" "OUTER"
            "ON" "GROUP" "BY" "ORDER" "HAVING" "LIMIT" "AS" "AND" "OR" "NOT" "IN" "IS" "LIKE"
            "BETWEEN" "UNION" "DISTINCT" "PRIMARY" "KEY" "FOREIGN" "REFERENCES" "DEFAULT")
          '("null" "NULL" "true" "false" "TRUE" "FALSE")
          'words)
    (list '("css") '() '(("/*" "*/")) "\"'" "_-" '() '() 'words)
    (list '("tex" "latex") '("%") '() "" "_" '() '() 'words)))

(define (code-names lang) (list-ref lang 0))
(define (code-line-comments lang) (list-ref lang 1))
(define (code-block-comments lang) (list-ref lang 2))
(define (code-quotes lang) (list-ref lang 3))
(define (code-word-more lang) (list-ref lang 4))
(define (code-keywords lang) (list-ref lang 5))
(define (code-constants lang) (list-ref lang 6))
(define (code-kind lang) (list-ref lang 7))

;; How a listing is read: the line of its language (language=, capitals
;; or small); #f where it names none or one that has no line, and where
;; listings are not coloured.
(define (code-language nd)
  (let ((said (attr-text "language" nd)))
    (if (and %html-code-colors% said)
        (let ((name (in-small said)))
          (let loop ((rest %html-code-languages%))
            (cond ((null? rest) #f)
                  ((member name (code-names (car rest))) (car rest))
                  (else (loop (cdr rest))))))
        #f)))

;; ---------------------------------------------------------------- reading

;; Does a text have this string at a place?
(define (at? s i what)
  (let ((m (string-length what)))
    (and (> m 0)
         (<= (+ i m) (string-length s))
         (equal? (string-ref s i) (string-ref what 0))
         (equal? (substring s i (+ i m)) what))))

;; The first of some strings a text has at a place; #f for none.
(define (which-at s i strings)
  (cond ((null? strings) #f)
        ((at? s i (car strings)) (car strings))
        (else (which-at s i (cdr strings)))))

;; Where a string is found in a text from a place on; the end of the
;; text where it is not.
(define (find-from s i what)
  (let ((n (string-length s)))
    (let loop ((k i))
      (cond ((>= k n) n)
            ((at? s k what) k)
            (else (loop (+ k 1)))))))

(define (line-end-from s i)
  (let ((n (string-length s)))
    (let loop ((k i))
      (if (or (>= k n) (line-end? (string-ref s k))) k (loop (+ k 1))))))

;; (the end of a line of a document is a record end, and a line feed
;; where the text was written by a stylesheet)
(define (line-end? c)
  (if (member c '(#\U-000D #\U-000A)) #t #f))

;; Where a string that opens at a place ends: behind the next of its
;; quotation mark that no backslash stands before; at the end of its
;; line where there is none there -- an apostrophe in a sentence opens
;; nothing that goes on --, but in a language of parentheses, where a
;; string goes over lines (lines?).
(define (string-end s i lines?)
  (let ((n (string-length s))
        (quote-mark (string-ref s i)))
    (let loop ((k (+ i 1)))
      (cond ((>= k n) n)
            ((and (not lines?) (line-end? (string-ref s k))) k)
            ((equal? (string-ref s k) #\\) (if (< (+ k 1) n) (loop (+ k 2)) n))
            ((equal? (string-ref s k) quote-mark) (+ k 1))
            (else (loop (+ k 1)))))))

(define %code-signs%
  '(#\space #\U-000A #\( #\) #\, #\; #\. #\= #\: #\" #\' #\{ #\} #\[ #\] #\U-003C #\> #\/
    #\- #\+ #\* #\U-0026 #\| #\! #\? #\% #\# #\@ #\\ #\^ #\~ #\` #\$ #\_ #\U-0009 #\U-000D))

;; Is a character part of a word: a letter, a digit, and what the
;; language adds?
(define (word-char? c more)
  (or (not (member c %code-signs%)) (in-string? c more)))

;; ... and in a language of parentheses: whatever is no blank, no
;; parenthesis, no quotation mark and begins no comment.
(define (lisp-char? c)
  (not (member c '(#\space #\U-000A #\( #\) #\" #\; #\' #\U-0009 #\U-000D #\[ #\]))))

(define (word-end s i lisp? more)
  (let ((n (string-length s)))
    (let loop ((k i))
      (if (and (< k n) (if lisp? (lisp-char? (string-ref s k)) (word-char? (string-ref s k) more)))
          (loop (+ k 1))
          k))))

;; What a word is: k for a keyword, n for a constant and what begins as
;; a number, a for a keyword argument of a language of parentheses
;; (name:); #f for any other.
(define (word-class word lang lisp?)
  (let ((first (string-ref word 0))
        (n (string-length word)))
    (cond ((member word (code-keywords lang)) "k")
          ((member word (code-constants lang)) "n")
          ((name-digit? first) "n")
          ((and lisp? (equal? first #\#)) "n")
          ((and lisp? (> n 1) (member first '(#\- #\+ #\.)) (name-digit? (string-ref word 1))) "n")
          ((and lisp? (> n 1) (equal? (string-ref word (- n 1)) #\:)) "a")
          (else #f))))

;; A piece in its colour.
(define (coloured class text)
  (h "span" (list (list "class" class)) (literal text)))

;; A text read as a language of words: what was read so far (out), what
;; lies before the place and has no colour (from `plain` on), the place.
(define (code-words s lang)
  (let ((n (string-length s))
        (lisp? (equal? (code-kind lang) 'lisp))
        (shell? (equal? (code-kind lang) 'shell))
        (more (code-word-more lang))
        (quotes (code-quotes lang)))
    (let loop ((i 0) (plain 0) (out (empty-sosofo)))
      (if (>= i n)
          (sosofo-append out (literal (substring s plain n)))
          (let* ((c (string-ref s i))
                 (block (let pairs ((rest (code-block-comments lang)))
                          (cond ((null? rest) #f)
                                ((at? s i (car (car rest))) (car rest))
                                (else (pairs (cdr rest))))))
                 (piece
                   (cond (block
                          (let ((close (find-from s (+ i (string-length (car block))) (cadr block))))
                            (cons "c" (if (< close n) (+ close (string-length (cadr block))) n))))
                         ((which-at s i (code-line-comments lang))
                          ;; (in a shell a number sign in a word begins none)
                          (if (and shell? (> i 0) (not (white? (string-ref s (- i 1)))))
                              #f
                              (cons "c" (line-end-from s i))))
                         ((in-string? c quotes) (cons "s" (string-end s i lisp?)))
                         ((and shell? (equal? c #\$) (< (+ i 1) n)
                               (or (word-char? (string-ref s (+ i 1)) more) (equal? (string-ref s (+ i 1)) #\{)))
                          (cons "e" (if (equal? (string-ref s (+ i 1)) #\{)
                                        (let ((close (find-from s i "}")))
                                          (if (< close n) (+ close 1) n))
                                        (word-end s (+ i 1) #f more))))
                         ((if lisp? (lisp-char? c) (word-char? c more))
                          (let* ((end (word-end s i lisp? more))
                                 (class (word-class (substring s i end) lang lisp?)))
                            ;; (a word without a colour is passed as a
                            ;; whole: the digits in it are no number)
                            (cons class end)))
                         (else #f))))
            (cond ((not piece) (loop (+ i 1) plain out))
                  ((not (car piece)) (loop (cdr piece) plain out))
                  (else
                   (loop (cdr piece) (cdr piece)
                         (sosofo-append out
                           (literal (substring s plain i))
                           (coloured (car piece) (substring s i (cdr piece))))))))))))

;; ----------------------------------------------------------------- markup

;; (written by their numbers: the files are read as SGML)
(define %code-comment-open% (string #\U-003C #\! #\- #\-))
(define %code-comment-close% "-->")
(define %code-section-open% (string #\U-003C #\! #\[))
(define %code-section-close% (string #\] #\] #\>))
(define %code-pi-open% (string #\U-003C #\?))
(define %code-declaration-open% (string #\U-003C #\!))

;; (a question mark ends a name: what closes a processing instruction)
(define (markup-name-char? c)
  (not (member c '(#\space #\U-000A #\U-0009 #\U-000D #\> #\/ #\= #\" #\' #\U-003C #\U-0026 #\; #\[ #\] #\?))))

(define (markup-name-end s i)
  (let ((n (string-length s)))
    (let loop ((k i))
      (if (and (< k n) (markup-name-char? (string-ref s k))) (loop (+ k 1)) k))))

;; Where a string that opens at i ends: behind the sign that opened it,
;; or at the end of the text.
(define (markup-string-end s i)
  (let* ((n (string-length s))
         (close (find-from s (+ i 1) (string (string-ref s i)))))
    (if (< close n) (+ close 1) n)))

;; "%name;" or the like at i: where it ends, or #f.
(define (markup-reference-end s i)
  (let* ((n (string-length s))
         (end (markup-name-end s (+ i 1))))
    (if (and (> end (+ i 1)) (< end n) (equal? (string-ref s end) #\;))
        (+ end 1)
        #f)))

;; A text read as markup. Outside a tag: a comment up to its end, a
;; reference, and what opens a tag, a processing instruction or a
;; declaration -- behind which the text is read as the inside of that
;; (in): in a tag and in a processing instruction the names of
;; attributes, their values, a number; in a declaration its strings,
;; the words behind a number sign, references to parameter entities and
;; comments between two pairs of hyphens, up to its end or to where its
;; own declarations begin.
(define (code-markup s)
  (let ((n (string-length s)))
    (let loop ((i 0) (plain 0) (in #f) (out (empty-sosofo)))
      (if (>= i n)
          (sosofo-append out (literal (substring s plain n)))
          (let* ((c (string-ref s i))
                 (piece
                   (cond ((equal? in 'tag)
                          (cond ((equal? c #\>) 'out)
                                ((member c '(#\" #\')) (cons "s" (markup-string-end s i)))
                                ((markup-name-char? c)
                                 (cons (if (name-digit? c) "n" "a") (markup-name-end s i)))
                                (else #f)))
                         ((equal? in 'declaration)
                          (cond ((member c '(#\> #\[)) 'out)
                                ((member c '(#\" #\')) (cons "s" (markup-string-end s i)))
                                ((and (equal? c #\%) (markup-reference-end s i))
                                 (cons "e" (markup-reference-end s i)))
                                ((and (equal? c #\#) (> (markup-name-end s (+ i 1)) (+ i 1)))
                                 (cons "k" (markup-name-end s (+ i 1))))
                                ((at? s i "--")
                                 (cons "c" (let ((close (find-from s (+ i 2) "--")))
                                             (if (< close n) (+ close 2) n))))
                                (else #f)))
                         ((at? s i %code-comment-open%)
                          (cons "c" (let ((close (find-from s i %code-comment-close%)))
                                      (if (< close n) (+ close 3) n))))
                         ((at? s i %code-section-open%)
                          (cons #f (let ((close (find-from s i %code-section-close%)))
                                     (if (< close n) (+ close 3) n))))
                         ((at? s i %code-pi-open%)
                          (list "d" i (markup-name-end s (+ i 2)) 'tag))
                         ((at? s i %code-declaration-open%)
                          (list "d" i (markup-name-end s (+ i 2)) 'declaration))
                         ((equal? c #\U-003C)
                          (let* ((from (if (and (< (+ i 1) n) (equal? (string-ref s (+ i 1)) #\/)) (+ i 2) (+ i 1)))
                                 (end (markup-name-end s from)))
                            (if (> end from) (list "t" from end 'tag) #f)))
                         ((and (member c '(#\U-0026 #\%)) (markup-reference-end s i))
                          (cons "e" (markup-reference-end s i)))
                         (else #f))))
            (cond ((not piece) (loop (+ i 1) plain in out))
                  ((equal? piece 'out) (loop (+ i 1) plain #f out))
                  ;; (what opens a tag, an instruction, a declaration: what
                  ;; follows is read as its inside)
                  ((pair? (cdr piece))
                   (loop (caddr piece) (caddr piece) (cadddr piece)
                         (sosofo-append out
                           (literal (substring s plain (cadr piece)))
                           (coloured (car piece) (substring s (cadr piece) (caddr piece))))))
                  ((not (car piece)) (loop (cdr piece) plain in out))
                  (else
                   (loop (cdr piece) (cdr piece) in
                         (sosofo-append out
                           (literal (substring s plain i))
                           (coloured (car piece) (substring s i (cdr piece))))))))))))

;; --------------------------------------------------------------- a listing

;; A text in the colours of a language.
(define (code-text s lang)
  (if (equal? (code-kind lang) 'markup)
      (code-markup s)
      (code-words s lang)))

;; What a listing holds, in the colours of its language: its text, and
;; the elements in it by their own rules, the text read anew behind
;; each.
(define (code-children nd lang)
  (if (node-list-empty? (first-element nd))
      (code-text (data nd) lang)
      (let ((s (data nd)))
        (let loop ((nl (children nd)) (from 0) (at 0) (out (empty-sosofo)))
          (cond ((node-list-empty? nl)
                 (sosofo-append out (code-text (substring s from at) lang)))
                ((gi (node-list-first nl))
                 (let ((behind (+ at (string-length (data (node-list-first nl))))))
                   (loop (node-list-rest nl) behind behind
                         (sosofo-append out
                           (code-text (substring s from at) lang)
                           (process-node-list (node-list-first nl))))))
                (else
                 (loop (node-list-rest nl) from
                       (+ at (string-length (data (node-list-first nl))))
                       out)))))))

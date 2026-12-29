;; filing.dsl -- the entries of an index made of the index terms of a
;; document, in the order of the alphabet.
;;
;; Nothing is set here: what an index term is filed by, the order of two
;; terms, the terms that are one entry. The index of the pages (index.dsl)
;; and that of the HTML pages (html-index.dsl) are both made of what this
;; file gives, so one is filed as the other.
;;
;; A term is filed by its letters and digits, whatever signs stand in it
;; or before it ("-a" under A; %index-file-by-letters%), and terms are
;; one line only where their text is the same: "-a" and "-A", "Enter" and
;; "enter()" are two, side by side. What marks a text up is not looked
;; at: a term written with markup and one written without are one line
;; (shown-term).

;; Has this index no entries of its own?
(define (index-made? nd)
  (node-list-empty? (select-elements (descendants nd) "indexentry")))

;; The terms an index is made of are those of what it stands in.
(define (index-scope nd)
  (if (equal? (gi nd) "setindex")
      (document-element nd)
      (let ((home (ancestor-named nd '("book" "article"))))
        (if (node-list-empty? home) (document-element nd) home))))

;; ------------------------------------------------------------------ keys

;; A text with every run of white space one space, and none at its ends.
(define (squeezed s)
  (let loop ((cs (string->list (string-trim s))) (space? #f) (out '()))
    (cond ((null? cs) (list->string (reverse out)))
          ((member (car cs) '(#\space #\U-0009 #\U-000A #\U-000D))
           (loop (cdr cs) #t out))
          (else (loop (cdr cs) #f (if space? (cons (car cs) (cons #\space out)) (cons (car cs) out)))))))

;; The order of the alphabet. The engine compares two texts only by the
;; rules of a language a stylesheet has defined, so the order is written
;; here: a group for each place in the alphabet, in it the letters that
;; share the place -- small and capital together, the plain letter before
;; those with a mark. So a letter with a mark is filed AS its plain
;; letter and headed by it (a German a, o or u with two dots under A, O
;; or U, as a German dictionary has them), and only tells apart what is
;; the same but for the mark. A letter that is in no group is filed
;; behind all of them, under itself.
(define %index-alphabet%
  '(
    (" ")
    ("0") ("1") ("2") ("3") ("4") ("5") ("6") ("7") ("8") ("9")
    ("aA" "\U-00E0;\U-00C0;" "\U-00E1;\U-00C1;" "\U-00E2;\U-00C2;" "\U-00E3;\U-00C3;" "\U-00E4;\U-00C4;" "\U-00E5;\U-00C5;" "\U-0101;\U-0100;")
    ("bB")
    ("cC" "\U-00E7;\U-00C7;" "\U-0107;\U-0106;" "\U-010D;\U-010C;")
    ("dD" "\U-010F;\U-010E;")
    ("eE" "\U-00E8;\U-00C8;" "\U-00E9;\U-00C9;" "\U-00EA;\U-00CA;" "\U-00EB;\U-00CB;" "\U-0113;\U-0112;" "\U-0119;\U-0118;")
    ("fF")
    ("gG")
    ("hH")
    ("iI" "\U-00EC;\U-00CC;" "\U-00ED;\U-00CD;" "\U-00EE;\U-00CE;" "\U-00EF;\U-00CF;")
    ("jJ")
    ("kK")
    ("lL" "\U-0142;\U-0141;")
    ("mM")
    ("nN" "\U-00F1;\U-00D1;" "\U-0144;\U-0143;")
    ("oO" "\U-00F2;\U-00D2;" "\U-00F3;\U-00D3;" "\U-00F4;\U-00D4;" "\U-00F5;\U-00D5;" "\U-00F6;\U-00D6;" "\U-00F8;\U-00D8;" "\U-014D;\U-014C;")
    ("pP")
    ("qQ")
    ("rR" "\U-0159;\U-0158;")
    ("sS" "\U-015B;\U-015A;" "\U-0161;\U-0160;" "\U-00DF;")
    ("tT" "\U-0165;\U-0164;")
    ("uU" "\U-00F9;\U-00D9;" "\U-00FA;\U-00DA;" "\U-00FB;\U-00DB;" "\U-00FC;\U-00DC;" "\U-016B;\U-016A;")
    ("vV")
    ("wW")
    ("xX")
    ("yY" "\U-00FD;\U-00DD;" "\U-00FF;\U-0178;")
    ("zZ" "\U-017A;\U-0179;" "\U-017C;\U-017B;" "\U-017E;\U-017D;")))

;; For every character of the alphabet: the character, its place, its
;; place among those that share it, its small form, its capital.
(define %index-characters%
  (let groups ((gs %index-alphabet%) (g 0) (out '()))
    (if (null? gs)
        out
        (groups (cdr gs)
                (+ g 1)
                (let pairs ((ps (car gs)) (p 0) (out out))
                  (if (null? ps)
                      out
                      (pairs (cdr ps)
                             (+ p 1)
                             (let* ((pair (car ps))
                                    (small (string-ref pair 0))
                                    (capital (string-ref pair (- (string-length pair) 1))))
                               (cons (list small g p small capital)
                                     (if (equal? small capital)
                                         out
                                         (cons (list capital g p small capital) out)))))))))))

;; The letters that are filed as their plain letter TWICE: the German
;; sharp s is "ss", as a German dictionary files it -- so "Fusion" stands
;; before the foot written with it, where one s alone would put the foot
;; first. Of two texts that are the same but for it, the one with two
;; plain letters comes first. It holds for every language: a text
;; without the letter is filed as it ever was.
(define %index-doubled% '(#\U-00DF))

;; The signs: what is no letter and no digit. A term is filed by its
;; letters and digits whatever signs stand in it or before it
;; (%index-file-by-letters%: "-a" under A, "%bf-size%" under B), and the
;; signs only tell apart what is the same but for them; else a sign has
;; its place before every digit and letter, in this order.
(define %index-signs%
  '(#\! #\" #\# #\$ #\% #\U-0026 #\' #\( #\) #\* #\+ #\, #\- #\. #\/ #\:
    #\; #\U-003C #\= #\> #\? #\@ #\[ #\\ #\] #\^ #\_ #\` #\{ #\| #\} #\~))

(define (sign-place c)
  (let loop ((rest %index-signs%) (n 1))
    (cond ((null? rest) #f)
          ((equal? (car rest) c) n)
          (else (loop (cdr rest) (+ n 1))))))

;; What a text is filed by, five things: the places of its letters and
;; digits in the alphabet; their places among those that share a place
;; (a before a with a mark); small or capital (small first); its signs;
;; and what it is headed by in the index -- its first letter as a
;; capital, "0" for a digit, "" for what has neither.
(define (filing-key s)
  (let loop ((cs (string->list s)) (places '()) (among '()) (cases '()) (signs '()) (head #f))
    (if (null? cs)
        (list (reverse places) (reverse among) (reverse cases) (reverse signs) (if head head ""))
        (let* ((c (car cs))
               (known (assoc c %index-characters%))
               (sign (if known #f (sign-place c))))
          (cond ((and known (equal? c #\space))
                 ;; (a space before the first letter is no place)
                 (if (and %index-file-by-letters% (null? places))
                     (loop (cdr cs) places among cases signs head)
                     (loop (cdr cs) (cons (cadr known) places) (cons 0 among) (cons 0 cases) signs head)))
                ((and known (member c %index-doubled%))
                 ;; (two places of its plain letter, and a letter's head)
                 (loop (cdr cs)
                       (cons (cadr known) (cons (cadr known) places))
                       (cons 0 (cons (caddr known) among))
                       (cons 0 (cons 0 cases))
                       signs
                       (if head
                           head
                           (string (list-ref (assoc (string-ref (car (list-ref %index-alphabet% (cadr known))) 0)
                                                    %index-characters%)
                                             4)))))
                (known
                 (loop (cdr cs)
                       (cons (cadr known) places)
                       (cons (caddr known) among)
                       (cons (if (and (equal? c (list-ref known 4)) (not (equal? c (cadddr known)))) 1 0) cases)
                       signs
                       (cond (head head)
                             ((equal? (cadddr known) (list-ref known 4)) "0")
                             (else (string (list-ref (assoc (string-ref (car (list-ref %index-alphabet% (cadr known))) 0)
                                                            %index-characters%)
                                                     4))))))
                ((and sign %index-file-by-letters%)
                 (loop (cdr cs) places among cases (cons sign signs) head))
                (sign
                 (loop (cdr cs) (cons (- sign 1000) places) (cons 0 among) (cons 0 cases) signs (if head head "")))
                (else
                 ;; a letter of no alphabet written here: behind them all,
                 ;; headed by itself
                 (loop (cdr cs) (cons 9999 places) (cons 0 among) (cons 0 cases) signs (if head head (string c)))))))))

;; What a part of a term is filed by -- what it says it is sorted as,
;; else its text -- and, last, its text as it stands: terms are one line
;; only where their TEXT is the same.
(define (term-key term name)
  (let ((part (first-child term name)))
    (if (node-list-empty? part)
        (append (filing-key "") (list ""))
        (let* ((text (squeezed (data part)))
               (as (attr-text "sortas" part))
               (key (filing-key (if as (squeezed as) text))))
          ;; (a text of signs alone is headed as one, whatever it says it
          ;; is sorted as)
          (if (and as (equal? (key-head (filing-key text)) ""))
              (list (car key) (cadr key) (caddr key) (cadddr key) "" text)
              (append key (list text)))))))

(define (key-head key) (list-ref key 4))

(define (key-text key) (list-ref key 5))

;; The entries: for every term that is filed (not the end of a range, not
;; one without a primary) a list of its three keys and the term.
(define (index-entries scope type)
  (let loop ((nl (select-elements (descendants scope) "indexterm")) (out '()))
    (if (node-list-empty? nl)
        (reverse out)
        (let* ((term (node-list-first nl))
               (first (term-key term "primary")))
          (loop (node-list-rest nl)
                (if (or (equal? (attr "class" term) "endofrange")
                        (equal? (key-text first) "")
                        (and type (not (equal? (attr "type" term) type))))
                    out
                    (cons (list first (term-key term "secondary") (term-key term "tertiary") term)
                          out)))))))

;; Two lists of numbers: -1 where the first is before the second, 1 where
;; it is behind it, 0 where they are the same.
(define (numbers-compared a b)
  (cond ((and (null? a) (null? b)) 0)
        ((null? a) -1)
        ((null? b) 1)
        ((= (car a) (car b)) (numbers-compared (cdr a) (cdr b)))
        ((> (car a) (car b)) 1)
        (else -1)))

;; Two keys: by the places, then by the marks, then small before capital,
;; then by the signs.
(define (keys-compared a b)
  (let levels ((a a) (b b) (left 4))
    (if (= left 0)
        0
        (let ((here (numbers-compared (car a) (car b))))
          (if (= here 0) (levels (cdr a) (cdr b) (- left 1)) here)))))

(define (same-entry? a b)
  (and (equal? (key-text (car a)) (key-text (car b)))
       (equal? (key-text (cadr a)) (key-text (cadr b)))
       (equal? (key-text (caddr a)) (key-text (caddr b)))))

;; Sorted by merging, by one part of the term (0 the primary, 1, 2):
;; entries that are filed alike stay in the order of the document.
(define (first-of l n)
  (let loop ((l l) (n n) (out '()))
    (if (= n 0) (reverse out) (loop (cdr l) (- n 1) (cons (car l) out)))))

(define (merged a b part)
  (let loop ((a a) (b b) (out '()))
    (cond ((null? a) (append (reverse out) b))
          ((null? b) (append (reverse out) a))
          ((= (keys-compared (list-ref (car b) part) (list-ref (car a) part)) -1)
           (loop a (cdr b) (cons (car b) out)))
          (else (loop (cdr a) b (cons (car a) out))))))

(define (sorted entries part)
  (let ((n (length entries)))
    (if (< n 2)
        entries
        (let ((half (quotient n 2)))
          (merged (sorted (first-of entries half) part) (sorted (list-tail entries half) part) part)))))

;; Sorted entries divided where the part's key changes: a list of lists.
(define (runs entries part)
  (let loop ((rest entries) (run '()) (out '()))
    (cond ((null? rest) (reverse (if (null? run) out (cons (reverse run) out))))
          ((or (null? run)
               (= (keys-compared (list-ref (car rest) part) (list-ref (car run) part)) 0))
           (loop (cdr rest) (cons (car rest) run) out))
          (else (loop (cdr rest) (list (car rest)) (cons (reverse run) out))))))

;; The entries of a run by the TEXT of the part: those of one text
;; together, the texts in the order they first come in. (Two terms may be
;; filed alike and read otherwise -- the same sortas, a sign of no
;; alphabet --: they are lines of their own, side by side.)
(define (by-text run part)
  (let loop ((rest run) (groups '()))
    (if (null? rest)
        (map reverse groups)
        (loop (cdr rest) (with-entry (car rest) groups part)))))

(define (with-entry e groups part)
  (cond ((null? groups) (list (list e)))
        ((equal? (key-text (list-ref e part)) (key-text (list-ref (car (car groups)) part)))
         (cons (cons e (car groups)) (cdr groups)))
        (else (cons (car groups) (with-entry e (cdr groups) part)))))

;; The entries in the order of the index: by the primary, those of one
;; primary by the secondary, those of one secondary by the tertiary.
(define (arranged entries part)
  (if (> part 2)
      entries
      (apply append
             (map (lambda (group) (arranged group (+ part 1)))
                  (apply append
                         (map (lambda (run) (by-text run part))
                              (runs (sorted entries part) part)))))))

;; The entries that are the same term, together: a list of lists.
(define (grouped entries)
  (let loop ((rest entries) (group '()) (out '()))
    (cond ((null? rest) (reverse (if (null? group) out (cons (reverse group) out))))
          ((or (null? group) (same-entry? (car rest) (car group)))
           (loop (cdr rest) (cons (car rest) group) out))
          (else (loop (cdr rest) (list (car rest)) (cons (reverse group) out))))))

;; The groups of one primary together: a list of lists of groups.
(define (by-primary groups)
  (let loop ((rest groups) (entry '()) (out '()))
    (cond ((null? rest) (reverse (if (null? entry) out (cons (reverse entry) out))))
          ((or (null? entry)
               (equal? (key-text (car (car (car rest)))) (key-text (car (car (car entry))))))
           (loop (cdr rest) (cons (car rest) entry) out))
          (else (loop (cdr rest) (list (car rest)) (cons (reverse entry) out))))))

;; The term whose text a line of the index is set with. Terms are one
;; line where their TEXT is the same, whatever marks it up, and an
;; identifier is marked up as the text marks it up -- a function, a
;; parameter, a key --, so the line is set with the first of its terms
;; that has any markup in this part; with the first of all where none
;; has.
(define (shown-term entries name)
  (let loop ((rest entries))
    (cond ((null? rest) (cadddr (car entries)))
          ((marked-up? (first-child (cadddr (car rest)) name)) (cadddr (car rest)))
          (else (loop (cdr rest))))))

(define (marked-up? part)
  (and (not (node-list-empty? part))
       (not (node-list-empty? (element-children part)))))

;; The term that ends the range this one begins.
(define (range-end term id index)
  (let loop ((nl (select-elements (descendants (index-scope index)) "indexterm")))
    (cond ((node-list-empty? nl) (empty-node-list))
          ((and (equal? (attr "class" (node-list-first nl)) "endofrange")
                (equal? (attr "startref" (node-list-first nl)) id))
           (node-list-first nl))
          (else (loop (node-list-rest nl))))))
